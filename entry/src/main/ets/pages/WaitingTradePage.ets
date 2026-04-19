import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { getTradeList, handleTrade, getGoods, sendMessage, getUserList } from '../services/ApiService';
import { TokenStorage } from '../stores/User';
import { GoodsInfo, SendMessageParams, TradeParams, UserInfo } from '../models/global';

interface Trade {
  trade_id: number;
  trade_status: number;
}

interface TradeHandleResult {
  code: number;
  message: string;
  data?: Trade
}

interface TradeListResult {
  code: number;
  message: string;
  data?: TradeParams[]
}

interface Result{
  code:number,
  message: string,
  data?: GoodsInfo[]
}
interface UserResult{
  code:number,
  message: string,
  data?: UserInfo[]
}
@Entry
@ComponentV2
export struct WaitingTradePage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local waitingTrades: TradeParams[] = []; // 待处理的交易（我申请的）
  @Local pendingTrades: TradeParams[] = []; // 等待处理的交易（别人申请我的）
  @Local finishedTrades: TradeParams[] = []; // 已处理的交易（别人申请我的）
  @Local goodsList: GoodsInfo[] = [];
  @Local userList: UserInfo[] = [];
  @Local activeTab: 0 | 1 | 2 = 0; // 0-待处理，1-等待处理
  @Local isLoading: boolean = false;

  async aboutToAppear(): Promise<void> {
    if (this.tokenStorage.token) {
      await this.loadData();
      await this.loadTradeData();
    }
  }

  async loadData() {
    this.isLoading = true;
    try {
      // 传入选中的分类ID，实现筛选
      const res: Result = await getGoods();
      const userRes: UserResult = await getUserList();
      if (res.code === 200 && userRes.code === 200) {
        this.goodsList = res.data || []
        this.userList = userRes.data || []
      } else {
        prompt.showDialog({message: '获取失败'})
      }
    } catch (error) {
      prompt.showToast({
        message: (error as Error).message || '获取商品失败',
        duration: 2000
      });
    } finally {
      this.isLoading = false;
    }
  }

  // 加载交易数据
  async loadTradeData(): Promise<void> {
    this.isLoading = true;
    try {
      const res: TradeListResult = await getTradeList(this.tokenStorage.userId);
      if (res.code === 200 && res.data) {
        // 分离待处理和等待处理的交易
        this.waitingTrades = res.data.filter(trade => trade.trade_status === 1 && trade.from_user_id === this.tokenStorage.userId);
        this.pendingTrades = res.data.filter(trade => trade.trade_status === 1 && trade.to_user_id === this.tokenStorage.userId);
        this.finishedTrades = res.data.filter(trade => trade.trade_status !== 1 && (trade.to_user_id === this.tokenStorage.userId || trade.from_user_id === this.tokenStorage.userId));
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

  // 处理交易（同意或拒绝）
  async handleTrade(trade: TradeParams, status: number): Promise<void> {
    try {
      const res: TradeHandleResult = await handleTrade(trade.trade_id, this.tokenStorage.userId, status);
      if (res.code === 200) {
        if (status === 2 || status === 3) {
          const sendParams: SendMessageParams = {
            user_id: trade.from_user_id,
            msg_type: 2,
            msg_content: status === 2 ? `“${this.tokenStorage.userInfo.user_nickname}”已同意您申请的${this.goodsList.find(item => item.goods_id === trade.goods_id)?.goods_name}，请尽快沟通细节` : `卖家已拒绝您申请的${this.goodsList.find(item => item.goods_id === trade.goods_id)?.goods_name}`,
            related_id: trade.goods_id
          }
          const sendRes: SendMessageParams = await sendMessage(sendParams);
        } else if (status === 4 || status === 5) {
          const sendParams: SendMessageParams = {
            user_id: trade.to_user_id,
            msg_type: 2,
            msg_content: status === 4 ? `您的${this.goodsList.find(item => item.goods_id === trade.goods_id)?.goods_name}，“${this.tokenStorage.userInfo.user_nickname}”反馈已收货` : `“${this.tokenStorage.userInfo.user_nickname}”已取消订单${this.goodsList.find(item => item.goods_id === trade.goods_id)?.goods_name}`,
            related_id: trade.goods_id
          }
          const sendRes: SendMessageParams = await sendMessage(sendParams);
        }

        prompt.showToast({
          message: status === 2 ? '交易已同意' : '交易已拒绝',
          duration: 2000
        });
        // 重新加载数据
        await this.loadTradeData();
      } else {
        prompt.showToast({ message: res.message || '操作失败', duration: 2000 });
      }
    } catch (error) {
      console.error('处理交易失败:', error);
      prompt.showToast({ message: '网络错误，请重试', duration: 2000 });
    }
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

  // 顶部导航栏
  @Builder
  buildHeader() {
    Row({ space: 12 }) {
      // 返回按钮
      Button() {
        Image($r('app.media.back'))
          .width(20)
          .height(20)
      }
      .width(20)
      .height(20)
      .position({x: 5, y: 0})
      .backgroundColor('#00ffffff')
      .zIndex(99)
      .onClick(() => {
        router.back();
      })

      Text('交易记录')
        .fontSize(18)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(Color.White)
    .border({ width: { bottom: 1 }, color: '#E5E5E5', style: BorderStyle.Solid })
  }

  // 标签栏
  @Builder
  buildTabBar() {
    Row({ space: 0 }) {
      this.buildTabItem('我的申请', 0, this.activeTab === 0)
      this.buildTabItem('待处理', 1, this.activeTab === 1)
      this.buildTabItem('已处理', 2, this.activeTab === 2)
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

  // 获取当前显示的交易列表
  get currentTradeList(): TradeParams[] {
    if (this.activeTab === 0) {
      return this.waitingTrades;
    } else if (this.activeTab === 1) {
      return this.pendingTrades;
    } else {
      return this.finishedTrades;
    }
  }

  // 交易列表
  @Builder
  buildTradeList() {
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
    } else if (this.currentTradeList.length === 0) {
      Column() {
        Image($r('app.media.null'))
          .width(120)
          .height(120)
          .fillColor('#CCCCCC')
        
        Text(this.activeTab === 0 ? '暂无待处理交易' : '暂无等待处理交易')
          .fontSize(16)
          .fontColor('#999999')
          .margin({ top: 16 })

        Text(this.activeTab === 0 ? '您还没有发起任何交易申请' : '还没有人向您申请交易')
          .fontSize(14)
          .fontColor('#CCCCCC')
          .margin({ top: 8 })
      }
      .width('100%')
      .height(200)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    } else {
      Column() {
        ForEach(this.currentTradeList, (trade: TradeParams) => {
          this.buildTradeItem(trade)
        })
      }
      .width('100%')
      .padding({bottom: 20})
    }
  }

  // 交易项
  @Builder
  buildTradeItem(trade: TradeParams) {
    Column({ space: 12 }) {
      // 交易信息头部
      Row({ space: 12 }) {
        // 交易状态标签
        Column() {
          Text(this.getTradeStatusText(trade.trade_status))
            .fontSize(12)
            .fontColor('#FFFFFF')
            .backgroundColor(this.getStatusColor(trade.trade_status))
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .borderRadius(12)
        }

        // 交易类型
        Text(trade.trade_type === 1 ? '购买' : '交换')
          .fontSize(12)
          .fontColor('#666666')
          .backgroundColor('#F0F0F0')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(12)

        Blank()

        // 时间
        Text(this.formatTime(trade.handle_time))
          .fontSize(12)
          .fontColor('#999999')
      }
      .width('100%')

      // 商品信息
      Row({ space: 12 }) {
        // 商品图片
        Image(this.goodsList.find(item => item.goods_id === trade.goods_id)?.goods_pic || $r('app.media.null'))
          .width(60)
          .height(60)
          .objectFit(ImageFit.Cover)
          .borderRadius(8)

        // 商品信息
        Column({ space: 4 }) {
          Text(this.goodsList.find(item => item.goods_id === trade.goods_id)?.goods_name)
            .fontSize(14)
            .fontColor('#333333')
            .fontWeight(FontWeight.Medium)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')

          Row({ space: 8 }) {
            if (trade.trade_type === 1) {
              Text(`¥${trade.apply_price}`)
                .fontSize(14)
                .fontColor('#FF3B30')
                .fontWeight(FontWeight.Medium)
            } else {
              Row(){
                Text(`交换：`)
                  .fontSize(14)
                  .fontColor('#333333')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(trade.apply_item)
                  .fontSize(14)
                  .fontColor('#FF3B30')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
              }.width('100%')
            }
            Blank()
          }
          .width('100%')

          if (trade.to_user_id === this.tokenStorage.userId) {
            Row({ space: 5 }){
              Text(`申请人：${this.userList.find(item => item.user_id === trade.from_user_id)?.user_nickname}`)
                .fontSize(12)
                .fontColor('#333333')
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })

              Image($r('app.media.chat'))
                .width(18)
                .fillColor('#ff4da4ff')
                .onClick(async () => {
                  router.pushUrl({
                    url: 'pages/ChatPage',
                    params: {
                      chatUserId: trade.from_user_id,
                      goodsId: trade.goods_id
                    }
                  });
                })
            }.width('100%')
          }
        }
        .layoutWeight(1)
      }
      .width('100%')
      .onClick(async () => {
        router.pushUrl({
          url: 'pages/GoodsDetailPage',
          params: { goods: JSON.stringify(this.goodsList.find(item => item.goods_id === trade.goods_id)) as string }
        });
      })

      // 交易备注
      if (trade.apply_desc) {
        Text(`备注：${trade.apply_desc}`)
          .fontSize(12)
          .fontColor('#666666')
          .width('100%')
          .textAlign(TextAlign.Start)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }

      // 操作按钮（仅在等待处理页面显示）
      if (this.activeTab === 1 && trade.trade_status === 1) {
        Row({ space: 12 }) {
          Button('同意')
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor('#34C759')
            .borderRadius(8)
            .layoutWeight(1)
            .height(36)
            .onClick(() => {
              this.handleTrade(trade, 2); // 2-已同意
            })

          Button('拒绝')
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor('#FF3B30')
            .borderRadius(8)
            .layoutWeight(1)
            .height(36)
            .onClick(() => {
              this.handleTrade(trade, 3); // 3-已拒绝
            })
        }
        .width('100%')
      }

      if (trade.trade_status === 2 && trade.from_user_id === this.tokenStorage.userId) {
        Row({ space: 12 }) {
          Button(){
            Text('取消订单')
              .fontSize(12)
              .fontColor('#fff')
              .fontWeight(600)
          }
            .backgroundColor('#d5ff3b30')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .borderRadius(12)
            .onClick(() => {
              this.handleTrade(trade, 5); // 5-已取消
            })

          Button(){
            Text('确认收货')
              .fontSize(12)
              .fontColor('#fff')
              .fontWeight(600)
          }
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .borderRadius(12)
            .backgroundColor('#ff17b1ff')
            .onClick(() => {
              this.handleTrade(trade, 4); // 4-已收货
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
      }
    }
    .width('90%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .margin({ top: 8, left: 16, right: 16 })
    .shadow({ radius: 2, color: '#00000010' })
  }

  // 获取交易状态文本
  getTradeStatusText(status: number): string {
    switch (status) {
      case 1: return '待处理';
      case 2: return '已同意';
      case 3: return '已拒绝';
      case 4: return '已完成';
      case 5: return '已取消';
      case 6: return '已售罄';
      default: return '未知';
    }
  }

  // 获取状态颜色
  getStatusColor(status: number): string {
    switch (status) {
      case 1: return '#FF9500'; // 待处理 - 橙色
      case 2: return '#34C759'; // 已同意 - 绿色
      case 3: return '#FF3B30'; // 已拒绝 - 红色
      case 4: return '#007AFF'; // 已完成 - 蓝色
      case 5: return '#FF3B30'; // 已取消 - 红色
      case 6: return '#8E8E93'; // 已售罄 - 灰色
      default: return '#8E8E93'; // 未知 - 灰色
    }
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      // 标签栏
      this.buildTabBar()

      // 交易列表
      Column() {
        Scroll() {
          this.buildTradeList()
        }
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}