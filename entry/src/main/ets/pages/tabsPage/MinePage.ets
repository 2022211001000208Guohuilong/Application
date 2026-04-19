import { UserInfo, GoodsInfo, CollectData, TradeParams } from '../../models/global';
import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { getGoods, getTradeList, getUserCollect } from '../../services/ApiService';
import { TokenStorage } from '../../stores/User';
import { draftData } from '../../models/DraftData';

interface Result{
  code:number,
  message: string,
  data?: GoodsInfo[]
}
interface CollectResult{
  code:number,
  message: string,
  data?: CollectData[]
}

interface TradeListResult {
  code: number;
  message: string;
  data?: TradeParams[]
}
@Entry
@ComponentV2
export struct MinePage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local myGoods: GoodsInfo[] = [];
  @Local favoriteGoods: GoodsInfo[] = [];
  @Local collectGoods: CollectData[] = [];
  @Local activeTab: 0 | 1 | 2 = 0;
  @Local isLoading: boolean = false;
  @Local recommendGoods: GoodsInfo[] = []
  @Local sellGoodsList: GoodsInfo[] = []
  @Local waitingTradeCount: number = 0; // 等待交易数量
  @Local tradesList: TradeParams[] = []

  async aboutToAppear(): Promise<void> {
    if (this.tokenStorage.token) {
      await this.loadCollectData();
      await this.loadGoodsData();
      await this.loadTradeData();
    }
  }

  // 监听 token 变化
  @Monitor('tokenStorage.token')
  async onTokenChange(): Promise<void> {
    if (this.tokenStorage.token) {
      await this.loadCollectData();
      await this.loadGoodsData();
      await this.loadTradeData();
    } else {
      this.recommendGoods = []
      this.myGoods = []
      this.favoriteGoods = []
      this.sellGoodsList = []
      this.collectGoods = []
    }
  }

  // 监听变化
  @Monitor('tokenStorage.isMineDataChange')
  async onChatChange(): Promise<void> {
    if (this.tokenStorage.isMineDataChange) {
      await this.loadCollectData();
      await this.loadGoodsData();
      await this.loadTradeData();
      this.tokenStorage.isMineDataChange = false
    }
  }

  // 加载交易数据
  async loadTradeData(): Promise<void> {
    this.isLoading = true;
    try {
      const res: TradeListResult = await getTradeList(this.tokenStorage.userId);
      if (res.code === 200 && res.data) {
        // 分离待处理和等待处理的交易
        // this.tradesList = res.data.filter(trade => trade.trade_status === 1 && (trade.to_user_id === this.tokenStorage.userId || trade.from_user_id === this.tokenStorage.userId));
        this.tradesList = res.data.filter(trade => trade.to_user_id === this.tokenStorage.userId || trade.from_user_id === this.tokenStorage.userId);
      } else {
        prompt.showToast({ message: res.message || '获取交易数据失败', duration: 2000 });
      }
    } catch (error) {
      console.error('加载交易数据失败:', error);
      prompt.showToast({ message: '网络错误，请重试', duration: 2000 });
    } finally {
      this.isLoading = false;
    }
  }

  //获取收藏列表
  async loadCollectData(): Promise<void> {
    this.isLoading = true
    const res: CollectResult = await getUserCollect(this.tokenStorage.userId)
    if (res.code ===200) {
      this.collectGoods = res.data || []
    } else {
      console.log('获取收藏失败！')
    }
    this.isLoading = false
  }

  async loadGoodsData() {
    this.isLoading = true;
    this.recommendGoods = []
    this.myGoods = []
    this.favoriteGoods = []
    this.sellGoodsList = []
    try {
      // 传入选中的分类ID，实现筛选
      const res: Result = await getGoods();
      if (res.code === 200) {
        this.recommendGoods = res.data || []
        this.myGoods = this.recommendGoods.filter((item) => item.user_id === this.tokenStorage.userId)
        this.favoriteGoods = this.recommendGoods.filter((item) => {
          for (const goods of this.collectGoods) {
            if (item.goods_id === goods.goods_id) {
              return true
            }
          }
          return false
        })
        this.sellGoodsList = this.myGoods.filter((item) => item.goods_status === 2)
      } else {
        prompt.showDialog({message: '获取失败'})
      }
      // console.log('数据111', this.myGoods.length, this.favoriteGoods.length, this.sellGoodsList.length)
    } catch (error) {
      prompt.showToast({
        message: (error as Error).message || '获取商品失败',
        duration: 2000
      });
      this.recommendGoods = [];
    } finally {
      this.isLoading = false;
    }
  }

  // 获取当前显示的商品列表
  get currentGoodsList(): GoodsInfo[] {
    switch (this.activeTab) {
      case 0:
        return this.myGoods;
      case 1:
        return this.favoriteGoods;
      case 2:
        return this.myGoods.filter(goods => goods.goods_status === 2); // 2表示已售出
      default:
        return [];
    }
  }

  // 显示提示
  showToast(message: string): void {
    console.log('Toast:', message);
  }

  @Builder
  buildUserHeader() {
    Column() {
      Row({ space: 12 }) {
        // 用户头像
        Image(this.tokenStorage.user_avatar || this.tokenStorage.userInfo.user_avatar || $r('app.media.avatar1'))
          .width(60)
          .height(60)
          .borderRadius(30)
          .objectFit(ImageFit.Cover)
          .onClick(() => {
            if (this.tokenStorage.token) {
              router.pushUrl({
                url:'pages/UserProfilePage'
              })
            } else {
              router.pushUrl({
                url:'pages/Login'
              })
            }
          })
        
        // 用户信息
        Column({ space: 4 }) {
          Text(this.tokenStorage.user_nickname || this.tokenStorage.userInfo.user_nickname || '未登录')
            .fontSize(18)
            .fontColor('#333333')
            .fontWeight(FontWeight.Bold)

          if (this.tokenStorage.token !== ''){
            Text(this.tokenStorage.introduction || this.tokenStorage.userInfo.introduction || '这个人很懒，什么都没写~')
              .fontSize(14)
              .fontColor('#666666')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }

        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        
        // 设置按钮
        Row() {
          Image($r('app.media.setting'))
            .width(18)
            .fillColor('#666666')
          Text('设置')
            .fontSize(14)
            .fontColor('#666')
        }
        .border({
          width: 1.5,
          color: '#666',
          radius: 20
        })
        .padding({top: 3, bottom: 3, left: 3, right: 3})
        .onClick(() => {
          router.pushUrl({
            url:'pages/Setting'
          })
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 20, bottom: 20 })
      .onClick(() => {
        if (this.tokenStorage.token === '') {
          router.pushUrl({
            url:'pages/Login'
          })
        }
      })
    }
    .width('100%')
    .backgroundColor(Color.White)
  }

  @Builder
    buildQuickActions() {
    Row() {
      this.buildQuickAction('我的发布', 0)
      this.buildQuickAction('我的收藏', 1)
      this.buildQuickAction('已售出', 2)

      Button() {
        Column({ space: 4 }) {
          Text(this.tradesList.length.toString())
            .fontSize(18)
            .fontColor('#007AFF')
            .fontWeight(FontWeight.Bold)

          Text('交易记录')
            .fontSize(12)
            .fontColor('#666666')
          // if (this.tradesList.length > 0) {
          //   Text(this.tradesList.length > 99? '99+' : this.tradesList.length.toString())
          //     .borderRadius('64lpx')
          //     .padding({top:'4lpx',bottom:'4lpx',left:'8lpx',right:'8lpx'})
          //     .fontColor('#fff')
          //     .fontSize('20lpx')
          //     .fontWeight(FontWeight.Bold)
          //     .position({x:'75lpx',y:'0lpx'})
          //     .backgroundColor('#fe4f4f')
          //     .textAlign(TextAlign.Center)
          // }
        }
      }
      .layoutWeight(1)
      .height(80)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        router.pushUrl({
          url: 'pages/WaitingTradePage'
        });

        // if (this.tokenStorage.token) {
        //   router.pushUrl({
        //     url: '/pages/AddressListPage'
        //   });
        // } else {
        //   prompt.showToast({ message: '请先登录', duration: 2000 });
        // }
      })

    }
    .width('100%')
    .backgroundColor(Color.White)
    .margin({ top: 8 })
  }

  @Builder
  buildQuickAction(title: string, tab: 0 | 1 | 2) {
    Button() {
      Column({ space: 4 }) {
        if (tab === 0) {
          Text(this.myGoods.length.toString())
            .fontSize(18)
            .fontColor('#007AFF')
            .fontWeight(FontWeight.Bold)
        } else if (tab === 1) {
          Text(this.favoriteGoods.length.toString())
            .fontSize(18)
            .fontColor('#007AFF')
            .fontWeight(FontWeight.Bold)
        } else {
          Text(this.sellGoodsList.length.toString())
            .fontSize(18)
            .fontColor('#007AFF')
            .fontWeight(FontWeight.Bold)
        }

        Text(title)
          .fontSize(12)
          .fontColor('#666666')
      }
    }
    .layoutWeight(1)
    .height(80)
    .backgroundColor(Color.Transparent)
    .onClick(() => {
      this.activeTab = tab;
    })
  }

  @Builder
  buildTabBar() {
    Row({ space: 0 }) {
      this.buildTabItem('我的发布', 0, this.activeTab === 0)
      this.buildTabItem('我的收藏', 1, this.activeTab === 1)
      this.buildTabItem('已售出', 2, this.activeTab === 2)
    }
    .width('100%')
    .backgroundColor(Color.White)
    .margin({ top: 8 })
    .border({ width: 1, color: '#E5E5E5', style: BorderStyle.Solid })
  }

  @Builder
  buildTabItem(title: string, tab: 0 | 1 | 2, isActive: boolean) {
    Button(title)
      .fontSize(14)
      .fontColor(this.activeTab === tab ? '#007AFF' : '#666666')
      .backgroundColor(Color.Transparent)
      .layoutWeight(1)
      .height(44)
      .border({ 
        width: this.activeTab === tab ? 2 : 0,
        color: '#007AFF', 
        style: BorderStyle.Solid 
      })
      .onClick(() => {
        this.activeTab = tab;
      })
  }

  @Builder
  buildGoodsList() {
    if (this.isLoading) {
      Column() {
        LoadingProgress()
          .width(40)
          .height(40)
        Text('加载中...')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ top: 12 })
      }
      .width('100%')
      .height(200)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    } else if (this.currentGoodsList.length === 0) {
      Column() {
        Image($r('app.media.null'))
          .width(120)
          .height(120)
          .fillColor('#CCCCCC')
        
        Text(this.getEmptyText())
          .fontSize(16)
          .fontColor('#999999')
          .margin({ top: 16 })

        if (this.tokenStorage.token === '') {
          Row() {
            Text('未登录？')
              .fontSize(14)
              .fontColor('#CCCCCC')
            Text('前往登录')
              .fontSize(14)
              .fontColor('#ff1c9dff')
              .onClick(() => {
                router.pushUrl({
                  url:'pages/Login'
                })
              })
          }
          .margin({ top: 8 })
        } else {
          Text(this.getEmptySubText())
            .fontSize(14)
            .fontColor('#CCCCCC')
            .margin({ top: 8 })
        }
      }
      .width('100%')
      .height(200)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    } else {
      // 使用Grid替代WaterFlow
      Column() {
        Grid() {
          ForEach(this.currentGoodsList, (goods: GoodsInfo) => {
            GridItem() {
              this.buildGoodsItem(goods)
            }
          })
        }
        .columnsTemplate('1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      }
      .width('100%')
      .layoutWeight(1)
    }
  }

  @Builder
  buildGoodsItem(goods: GoodsInfo) {
    Column({ space: 8 }) {
      // 商品图片
      Stack() {
        Image(goods.goods_pic.split(',')[0])
          .width('100%')
          .height(120)
          .objectFit(ImageFit.Cover)
          .borderRadius(8)
        
        // 状态标签
        if (goods.goods_status === 2) { // 已售出
          Text('已售出')
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor('#00000080')
            .borderRadius(4)
            .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            .position({ x: 8, y: 8 })
        }
        
        // 新品标签
        if (goods.goods_type === 1) {
          Text('全新')
            .fontSize(10)
            .fontColor(Color.White)
            .backgroundColor('#FF3B30')
            .borderRadius(4)
            .padding({ left: 4, right: 4, top: 2, bottom: 2 })
            .position({ x: 8, y: goods.goods_status === 2 ? 24 : 8 })
        }
      }
      .width('100%')
      .aspectRatio(1)

      // 商品信息
      Column({ space: 4 }) {
        Text(goods.goods_name)
          .fontSize(14)
          .fontColor('#333333')
          .fontWeight(FontWeight.Medium)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        
        Row() {
          if (goods.goods_type === 1) {
            Text(goods.exchange_want)
              .fontSize(11)
              .fontColor('#FF3B30')
              .fontWeight(FontWeight.Bold)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          } else {
            Text(`¥${goods.goods_price}`)
              .fontSize(16)
              .fontColor('#FF3B30')
              .fontWeight(FontWeight.Bold)
          }
        }
        .width('100%')
        
        Row() {
          Text(`${goods.browse_count}浏览`)
            .fontSize(10)
            .fontColor('#999999')
          
          Blank()
          Text(this.formatTime(goods.create_time))
            .fontSize(10)
            .fontColor('#999999')
        }
        .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height(250)
    .padding(8)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({ radius: 2, color: '#00000010' })
    .onClick(() => {
      if (this.activeTab !== 2) {
        router.pushUrl({
          url: 'pages/GoodsDetailPage',
          params: { goods: JSON.stringify(goods) as string }
        });
      }
    })
  }

  // 格式化时间
  formatTime(timeString: string): string {
    const time = new Date(timeString);
    const now = new Date();
    const diff = now.getTime() - time.getTime();
    
    const days = Math.floor(diff / (1000 * 60 * 60 * 24));
    const hours = Math.floor(diff / (1000 * 60 * 60));
    const minutes = Math.floor(diff / (1000 * 60));
    
    if (days > 0) {
      return `${days}天前`;
    } else if (hours > 0) {
      return `${hours}小时前`;
    } else if (minutes > 0) {
      return `${minutes}分钟前`;
    } else {
      return '刚刚';
    }
  }

  // 获取空状态文本
  getEmptyText(): string {
    switch (this.activeTab) {
      case 0: return '暂无发布';
      case 1: return '暂无收藏';
      case 2: return '暂无售出记录';
      default: return '暂无数据';
    }
  }

  // 获取空状态副文本
  getEmptySubText(): string {
    switch (this.activeTab) {
      case 0: return '快去发布你的闲置物品吧';
      case 1: return '收藏你喜欢的商品吧';
      case 2: return '售出商品会显示在这里';
      default: return '';
    }
  }

  build() {
    Stack() {
      Column() {
        // 用户信息头部
        this.buildUserHeader()

        // 快捷操作
        this.buildQuickActions()

        // 标签栏
        this.buildTabBar()

        // 商品列表
        this.buildGoodsList()
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5F5F5')
    }
    .width('100%')
    .height('100%')
  }
}