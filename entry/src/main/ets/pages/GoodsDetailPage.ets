import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import {
  incrementBrowseCount, addCollect, deleteCollect, getUserCollect, editGoods,
  getTrade, reportUserBehavior
} from '../services/ApiService';
import { CollectData, EditGoodsParams, GoodsInfo, TradeParams } from '../models/global'
import { TokenStorage } from '../stores/User';
import { GoodsStorage } from '../stores/Goods';

interface PerformanceStats {
  successRate?: number;
  averageLoadTime?: number;
  cacheHitRate?: number;
}
interface CollectId {
  collect_id: number;
}

interface Collect {
  code: number;
  message: string;
  data: CollectId;
}
interface CollectResult {
  code: number,
  message: string,
  data?: CollectData[]
}
interface Trade {
  code: number,
  message: string,
  data?: TradeParams[]
}

@Entry
@ComponentV2
struct GoodsDetailPage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local goodsStorage: GoodsStorage = AppStorageV2.connect(GoodsStorage, 'GOODS', () => new GoodsStorage())!
  @Local goods: GoodsInfo = {
    goods_id: 0,
    user_id: 0,
    cate_id: 0,
    goods_name: '',
    goods_desc: '',
    goods_pic: '',
    goods_new_level: 0,
    goods_type: 0,
    goods_price: 0,
    exchange_want: '',
    goods_lng: 0,
    goods_lat: 0,
    goods_status: 0,
    browse_count: 0,
    create_time: '',
    update_time: ''
  };
  // 加载状态
  @Local isLoading: boolean = true;
  @Local isShow: boolean = true;
  // 错误状态
  @Local hasError: boolean = false;
  // 收藏状态
  @Local isCollected: boolean = false;
  // 图片URL列表（支持多图）
  @Local imageUrls: string[] = [];
  // 性能监控状态
  @Local performanceStats: PerformanceStats | null = null;
  @Local collectGoodsList: CollectData[] = [];
  @Local isHaveTrade: boolean = false;

  async aboutToAppear(): Promise < void> {
    this.loadGoodsData();
    if(this.tokenStorage.userId !== this.goods.user_id) {
    await incrementBrowseCount(this.goods.goods_id)
    this.goods.browse_count++
  }

  if (this.tokenStorage.token) {
    if (this.tokenStorage.userId !== this.goods.user_id) {
      reportUserBehavior({
        user_id: this.tokenStorage.userId,
        action_type: 2,
        goods_id: this.goods.goods_id,
        cate_id: this.goods.cate_id
      }).catch(() => { })
    }
    await this.loadTradeData();
    await this.loadCollectData()
    if (this.collectGoodsList.find((item) => item.user_id === this.tokenStorage.userId && item.goods_id === this.goods.goods_id)) {
      this.isCollected = true
    }
  }
  // console.log('详情页', this.isCollected, this.collectGoodsList)
}

// 监听 token 变化
@Monitor('goodsStorage.goodsChange')
async onTokenChange(): Promise < void> {
  if(this.goodsStorage.goodsChange) {
  await this.loadTradeData();
  this.goods = this.goodsStorage.goods
  this.initializeImageUrls()
  this.tokenStorage.isMineDataChange = true
  this.goodsStorage.goodsChange = false
}

  }

  async submitGoods(): Promise < void> {
  try {
    const goodsData: EditGoodsParams = {
      goods_id: this.goods.goods_id,
      user_id: this.tokenStorage.userId,
      cate_id: this.goods.cate_id,
      goods_name: this.goods.goods_name,
      goods_desc: this.goods.goods_desc,
      goods_pic: this.goods.goods_pic,
      goods_new_level: this.goods.goods_new_level,
      goods_type: this.goods.goods_type,
      goods_price: this.goods.goods_price,
      exchange_want: this.goods.exchange_want,
      goods_lng: this.goods.goods_lng,
      goods_lat: this.goods.goods_lat,
      goods_status: 1
    };
    const success = await editGoods(goodsData);
    if(success) {
      this.goods.goods_status = 1
      this.goodsStorage.goods = this.goods
      this.goodsStorage.goodsChange = true
      this.isShow = false
      prompt.showToast({ message: '上架成功' });
    }
  } catch(error) {
    console.error('提交失败:', error);
    prompt.showToast({ message: '上架失败，请重试' });
  }
}

  async loadTradeData() {
  this.isLoading = true;
  this.hasError = false;
  try {
    const tradeRes: Trade = await getTrade(this.tokenStorage.userId, this.goods.goods_id)
    // console.log('11111', tradeRes.data?.find(item => [1, 2, 4].includes(item.trade_status)))
    if (tradeRes.code === 200 && tradeRes.data?.some(item => [1, 2, 4].includes(item.trade_status))) {
      this.isHaveTrade = true
    }
  } catch (error) {
    console.error('加载数据失败:', error);
    this.hasError = true;
  } finally {
    this.isLoading = false;
  }
}


  // 异步加载商品数据
  async loadGoodsData() {
  this.isLoading = true;
  this.hasError = false;

  try {
    const params = router.getParams() as Record<string, string>;
    if (params) {
      // 方式1：直接传递goods对象（JSON字符串）
      if (params['goods']) {
        try {
          this.goods = JSON.parse(params['goods']);
          this.goodsStorage.goods = this.goods
          // 初始化图片URL列表
          this.initializeImageUrls();
          // 智能预加载图片
          // await this.smartPreloadImages();
        } catch (e) {
          console.error('解析商品数据失败:', e);
          this.hasError = true;
        }
      }
      // 方式2：传递goodsId（预留后续接口调用）
      else if (params['goodsId']) {
        console.log('商品ID:', params['goodsId']);
        // 后续可调用getGoodsDetail接口加载数据
        // await this.loadGoodsDetail(params['goodsId']);
      }
    }
  } catch (error) {
    console.error('加载商品数据失败:', error);
    this.hasError = true;
  } finally {
    this.isLoading = false;
  }
}

// 初始化图片URL列表
initializeImageUrls() {
  this.imageUrls = [];
  if (this.goods.goods_pic) {
    // 支持多图（这里假设goods_pic是逗号分隔的URL字符串）
    const pics = this.goods.goods_pic.split(',').map(pic => pic.trim()).filter(pic => pic);
    if (pics.length > 0) {
      this.imageUrls = pics;
    } else {
      this.imageUrls = [this.goods.goods_pic];
    }
  }
}

  //获取收藏列表
  async loadCollectData(): Promise < void> {
  this.isLoading = true
    const res: CollectResult = await getUserCollect(this.tokenStorage.userId)
    if(res.code === 200) {
  this.collectGoodsList = res.data || []
} else {
  console.log('获取收藏失败！')
}
this.isLoading = false
  }

// 格式化时间
formatTime(timeString: string): string {
  if (!timeString) return '未知时间';
  const time = new Date(timeString);
  const now = new Date();
  const diff = now.getTime() - time.getTime();

  const days = Math.floor(diff / (1000 * 60 * 60 * 24));
  const hours = Math.floor(diff / (1000 * 60 * 60));
  const minutes = Math.floor(diff / (1000 * 60));

  if (days > 0) return `${days}天前`;
  if (hours > 0) return `${hours}小时前`;
  if (minutes > 0) return `${minutes}分钟前`;
  return '刚刚';
}

// 获取商品新旧程度文本
getGoodsNewText(): string {
  switch (this.goods.goods_new_level) {
    case 1: return '全新';
    case 2: return '99新';
    case 3: return '95新';
    case 4: return '9成新';
    default: return '其他';
  }
}

  // (取消)收藏商品
  async collectGoods(): Promise < void> {
  if(this.tokenStorage.token) {
  this.isCollected = !this.isCollected;
}
if (this.isCollected) {
  const res: Collect = await addCollect(this.tokenStorage.userId, this.goods.goods_id)
  if (res.code === 200 && this.tokenStorage.token) {
    reportUserBehavior({
      user_id: this.tokenStorage.userId,
      action_type: 3,
      goods_id: this.goods.goods_id,
      cate_id: this.goods.cate_id
    }).catch(() => { })
  }
  prompt.showToast({
    message: res.code === 200 ? '收藏成功' : '请登录',
    duration: 1000
  });
} else {
  await deleteCollect(this.tokenStorage.userId, this.goods.goods_id)
  prompt.showToast({
    message: '取消收藏',
    duration: 1000
  });
}
this.tokenStorage.isMineDataChange = true
  }

// 联系卖家
contactSeller() {
  // 模拟联系卖家功能
  prompt.showToast({
    message: `正在联系卖家...`,
    duration: 1500
  });

  // 延迟执行实际联系逻辑
  setTimeout(() => {
    prompt.showToast({
      message: '功能开发中，敬请期待',
      duration: 2000
    });
  }, 1600);
}

// 分享商品
shareGoods() {
  prompt.showToast({
    message: '分享功能开发中',
    duration: 1500
  });
}

build() {
  Column() {
    if (this.isLoading) {
      // 显示骨架屏
      this.buildLoadingState()
    } else if (this.hasError) {
      // 错误状态
      this.buildErrorState()
    } else {
      // 正常显示商品详情
      this.buildGoodsContent()
    }

    // 性能监控显示（开发模式）
    // if (this.performanceStats && this.performanceStats.totalRequests > 0) {
    //   this.buildPerformanceMonitor()
    // }
  }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
}

// 加载状态
@Builder
buildLoadingState() {
  Column({ space: 20 }) {
    Image($r('app.media.null'))
      .width(120)
      .height(120)

    Text('加载中...')
      .fontSize(18)
      .fontColor('#666666')

    Progress({ value: 0, total: 100 })
      .width(200)
      .height(4)
  }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
}

// 错误状态
@Builder
buildErrorState() {
  Column({ space: 20 }) {
    Image($r('app.media.null'))
      .width(120)
      .height(120)

    Text('加载失败')
      .fontSize(18)
      .fontColor('#666666')

    Text('请检查网络连接后重试')
      .fontSize(14)
      .fontColor('#999999')

    Button('重新加载')
      .width(120)
      .height(40)
      .backgroundColor('#FF3B30')
      .fontColor(Color.White)
      .borderRadius(20)
      .onClick(() => {
        this.loadGoodsData();
      })
  }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
}

// 商品内容
@Builder
buildGoodsContent() {
  Column() {
    // 2. 商品图片轮播区域
    this.buildImageCarousel()

    // 3. 商品信息卡片
    this.buildGoodsInfoCard()

    // 4. 商品详情描述区域
    this.buildGoodsDesc()

    // 5. 底部操作按钮（固定底部）
    this.buildBottomButton()
  }
    .width('100%')
    .height('100%')
  // .padding({ bottom: 80 }) // 给底部按钮预留更多空间
}

// 商品图片域
@Builder
buildImageCarousel() {
  Column() {
    Stack() {
      Row({ space: 8 }) {
        // 返回按钮
        Button() {
          Image($r('app.media.back'))
            .width(20)
            .height(20)
            .fillColor('#333333')
        }
          .width(40)
          .height(40)
          .borderRadius(20)
          .backgroundColor('#bcffffff')
          .shadow({ radius: 4, color: '#00000010', offsetY: 2 })
          .onClick(() => {
            router.back();
          })

        Blank()

        // 分享按钮
        Button() {
          Text('分享')
            .fontSize(14)
            .fontColor('#333333')
        }
          .width(40)
          .height(40)
          .borderRadius(20)
          .backgroundColor('#bcffffff')
          .shadow({ radius: 4, color: '#00000010', offsetY: 2 })
          .onClick(() => {
            this.shareGoods();
          })

        // 更多按钮
        Button() {
          Text('更多')
            .fontSize(14)
            .fontColor('#333333')
        }
          .width(40)
          .height(40)
          .borderRadius(20)
          .backgroundColor('#bcffffff')
          .shadow({ radius: 4, color: '#00000010', offsetY: 2 })
      }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8 })
        .zIndex(100)
      if (this.imageUrls.length > 0) {
        // 使用简单图片显示
        Swiper() {
          ForEach(this.imageUrls, (item: string, index: number) => {
            Image(item)
              .width('100%')
              .height(280)
              .objectFit(ImageFit.Cover)
          })
        }
        // Image(this.imageUrls[0])
        //   .width('100%')
        //   .height(280)
        //   .objectFit(ImageFit.Cover)
      } else {
        // 无图片时的占位
        Image($r('app.media.null'))
          .width('100%')
          .height(280)
          .objectFit(ImageFit.Cover)
      }
    }
      .alignContent(Alignment.TopStart)
  }
    .width('100%')
    .height(285)
}

// 商品信息卡片
@Builder
buildGoodsInfoCard() {
  Column({ space: 16 }) {
    // 商品标题
    Row({ space: 5 }) {
      // 商品状态标签
      if (this.goods.goods_new_level > 0 || this.goods.goods_status !== 1) {
        if (this.goods.goods_new_level > 0) {
          Text(this.getGoodsNewText())
            .fontSize(12)
            .fontColor(Color.White)
            .backgroundColor('#FF3B30')
            .borderRadius(12)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
        }

        if ([2, 4].includes(this.goods.goods_status) && this.isShow) {
          Text('已下架')
            .fontSize(12)
            .fontColor(Color.White)
            .backgroundColor('#999999')
            .borderRadius(12)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
        }
        if (this.goods.goods_status === 3 && this.isShow) {
          Text('审核中')
            .fontSize(12)
            .fontColor(Color.White)
            .backgroundColor('#fff1a200')
            .borderRadius(12)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
        }
      }
      Text(`${this.goods.goods_name || '商品名称'}（${this.goods.goods_type === 1 ? '只换' : (this.goods.goods_type === 2 ? '只卖' : '可换可卖')}）`)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .width('100%')
        .textAlign(TextAlign.Start)
    }
      .width('100%')


    // 价格/交换信息
    Row({ space: 12 }) {
      if (this.goods.goods_type === 1) {
        // 交换类型
        Column({ space: 4 }) {
          // Text('交换')
          //   .fontSize(12)
          //   .fontColor('#666666')

          Text(this.goods.exchange_want || '可交换物品')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FF3B30')
        }
      } else if (this.goods.goods_type === 2) {
        // 购买类型
        Text(`¥${this.goods.goods_price}`)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FF3B30')
      } else {
        Column({ space: 10 }){
          Text(`¥${this.goods.goods_price}`)
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FF3B30')
          Text(`可${this.goods.exchange_want}`)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FF3B30')
        }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Start)
          .alignItems(HorizontalAlign.Start)
      }

      Blank()

    }
      .width('100%')

    // 商品描述（摘要）
    if (this.goods.goods_desc) {
      Text(this.goods.goods_desc.length > 50 ?
        this.goods.goods_desc.substring(0, 50) + '...' : this.goods.goods_desc)
        .fontSize(14)
        .fontColor('#666666')
        .lineHeight(18)
        .width('100%')
        .textAlign(TextAlign.Start)
    }

    // 浏览量和时间
    Row({ space: 4 }) {
      Text(`浏览 ${this.goods.browse_count || 0}`)
        .fontSize(12)
        .fontColor('#999999')

      Text(this.formatTime(this.goods.create_time))
        .fontSize(12)
        .fontColor('#999999')
    }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
  }
    .width('100%')
    .backgroundColor(Color.White)
    .padding(16)
    .borderRadius(12)
    .shadow({ radius: 8, color: '#00000010', offsetY: 2 })
}

// 商品详情描述
@Builder
buildGoodsDesc() {
  Column({ space: 12 }) {
    Row({ space: 8 }) {
      Image($r('app.media.description'))
        .width(18)

      Text('商品详情')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#333333')
    }
      .width('100%')

    Text(this.goods.goods_desc || '暂无商品描述')
      .fontSize(14)
      .fontColor('#666666')
      .lineHeight(20)
      .width('100%')
  }
    .width('100%')
    .backgroundColor(Color.White)
    .padding(16)
    .margin({ top: 8 })
    .borderRadius(12)
    .shadow({ radius: 8, color: '#00000010', offsetY: 2 })
}

// 底部操作按钮
@Builder
buildBottomButton() {
  if (this.goods.user_id === this.tokenStorage.userId) {
    Row({ space: 20 }) {
      Button() {
        Column({ space: 2 }) {
          Text('修改商品信息')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(Color.White)
        }
      }
        .height(52)
        .backgroundColor('#ff079aff')
        .borderRadius(52)
        .layoutWeight(1)
        .onClick(() => {
          router.pushUrl({
            url: 'pages/EditPage',
            params: {
              goods: JSON.stringify(this.goods) as string,
            }
          })
        })

      if (this.goods.goods_status === 4 && this.isShow) {
        Button() {
          Column({ space: 2 }) {
            Text('重新上架')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(Color.White)
          }
        }
          .height(52)
          .layoutWeight(1)
          .backgroundColor('#ffff6e00')
          .borderRadius(52)
          .onClick(() => {
            this.submitGoods()
          })
      }
    }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 24, top: 8 })
      .backgroundColor(Color.White)
      .position({ bottom: 0, left: 0 })
      .shadow({ radius: 16, color: '#00000020', offsetY: -4 })
      .border({ width: { top: 1 }, color: '#F0F0F0' })
  } else {
    Row({ space: 20 }) {
      // 收藏按钮
      Column({ space: 7 }) {
        Image($r('app.media.collect'))
          .width(20)
          .fillColor(this.isCollected ? '#ffff0000' : '#bfbfbf')

        Text('收藏')
          .fontSize(14)
      }
        // .flexGrow(1)
        // .height(52)
        // .borderRadius(12)
        .padding({ top: 3 })
        .onClick(() => {
          this.collectGoods();
        })

      // 客服按钮
      Column({ space: 3 }) {
        Image($r('app.media.chat'))
          .width(28)
          .fillColor('#bfbfbf')

        Text('聊聊')
          .fontSize(14)
      }
        .onClick(() => {
        router.pushUrl({
          url: 'pages/ChatPage',
          params: {
            chatUserId: this.goods.user_id,
            goodsId: this.goods.goods_id
          }
        });
      })

      if (this.goods.goods_status === 1) {
        // 购买/交换按钮
        if (this.isHaveTrade) {
          Button() {
            Column({ space: 2 }) {
              Text('已提交申请')
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor(Color.White)
            }
          }
            .flexGrow(2)
            .height(52)
            .backgroundColor('#ffc1c1c1')
            .borderRadius(12)
        } else {
          if (this.goods.goods_type === 3) {
            Button() {
              Column({ space: 2 }) {
                Text('立即交换')
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Color.White)
              }
            }
              .flexGrow(2)
              .height(52)
              .backgroundColor('#FF3B30')
              .borderRadius(12)
              .onClick(() => {
                if (this.tokenStorage.token) {
                  router.pushUrl({
                    url: 'pages/SettlementPage',
                    params: {
                      goods: JSON.stringify(this.goods) as string,
                      tradeType: 2
                    }
                  })
                } else {
                  router.pushUrl({
                    url: 'pages/Login'
                  })
                }

              })
            Button() {
              Column({ space: 2 }) {
                Text('立即购买')
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Color.White)
              }
            }
              .flexGrow(2)
              .height(52)
              .backgroundColor('#ffffa620')
              .borderRadius(12)
              .onClick(() => {
                if (this.tokenStorage.token) {
                  router.pushUrl({
                    url: 'pages/SettlementPage',
                    params: {
                      goods: JSON.stringify(this.goods) as string,
                      tradeType: 1
                    }
                  })
                } else {
                  router.pushUrl({
                    url: 'pages/Login'
                  })
                }
              })
          } else {
            Button() {
              Column({ space: 2 }) {
                Text(this.goods.goods_type === 1 ? '立即交换' : '立即购买')
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Color.White)

                Text(this.goods.goods_type === 1 ? '发起交换请求' : '发起购买请求')
                  .fontSize(10)
                  .fontColor('rgba(255,255,255,0.8)')
              }
            }
              .flexGrow(2)
              .height(52)
              .backgroundColor(this.goods.goods_type === 1 ? '#FF3B30' : '#ffffa620')
              .borderRadius(12)
              .onClick(() => {
                if (this.tokenStorage.token) {
                  router.pushUrl({
                    url: 'pages/SettlementPage',
                    params: {
                      goods: JSON.stringify(this.goods) as string,
                      tradeType: this.goods.goods_type === 1 ? 2 : 1
                    }
                  })
                } else {
                  router.pushUrl({
                    url: 'pages/Login'
                  })
                }
              })
          }
        }
      } else {
        Button() {
          Column({ space: 2 }) {
            Text('已下架')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(Color.White)
          }
        }
          .flexGrow(2)
          .height(52)
          .backgroundColor('#ffc1c1c1')
          .borderRadius(12)
      }
    }
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 24, top: 8 })
      .backgroundColor(Color.White)
      .position({ bottom: 0, left: 0 })
      .shadow({ radius: 16, color: '#00000020', offsetY: -4 })
      .border({ width: { top: 1 }, color: '#F0F0F0' })
  }
}

// 性能监控显示（开发模式）
@Builder
buildPerformanceMonitor() {
  Column({ space: 4 }) {
    Text(`图片加载: ${(this.performanceStats?.successRate ?? 0) * 100}% 成功率`)
      .fontSize(10)
      .fontColor('#666666')

    Text(`平均耗时: ${((this.performanceStats?.averageLoadTime ?? 0)).toFixed(1)}ms`)
      .fontSize(10)
      .fontColor('#666666')

    Text(`缓存命中: ${((this.performanceStats?.cacheHitRate ?? 0) * 100).toFixed(1)}%`)
      .fontSize(10)
      .fontColor('#666666')
  }
    .padding(4)
    .backgroundColor('rgba(0,0,0,0.1)')
    .borderRadius(4)
    .position({ x: 8, y: 60 })
    .zIndex(99)
}
}
