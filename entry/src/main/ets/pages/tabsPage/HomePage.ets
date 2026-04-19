import { Category, SystemNotice, GoodsInfo, GetUserListParams } from '../../models/global';
import { ResourceUtil } from '../../utils/ResourceUtil';
import prompt from '@ohos.prompt';
import router from '@ohos.router';
import { getGoods, getCategory, getNoticeList, getRecommendGoods, reportUserBehavior } from '../../services/ApiService';
import { AppStorageV2 } from '@kit.ArkUI';
import { TokenStorage } from '../../stores/User';
import { draftData } from '../../models/DraftData';

interface Result {
  code: number,
  message: string,
  data?: GoodsInfo[]
}
interface CategorResult {
  code: number,
  message: string,
  data?: Category[]
}

@Entry
@ComponentV2
export struct HomePage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  scroller: Scroller = new Scroller();
  @Local categories: Category[] = [
    {
      cate_id: 1,
      parent_cate_id: 0,
      cate_name: "家居用品",
      cate_icon: "https://example.com/cate3.png",
      is_show: 1
    },
    {
      cate_id: 2,
      parent_cate_id: 0,
      cate_name: "服饰鞋帽",
      cate_icon: "https://example.com/cate4.png",
      is_show: 1
    },
    {
      cate_id: 3,
      parent_cate_id: 1,
      cate_name: "手机",
      cate_icon: "https://example.com/cate1_1.png",
      is_show: 1
    },
    {
      cate_id: 4,
      parent_cate_id: 1,
      cate_name: "平板电脑",
      cate_icon: "https://example.com/cate1_2.png",
      is_show: 1
    },
    {
      cate_id: 5,
      parent_cate_id: 1,
      cate_name: "耳机音箱",
      cate_icon: "https://example.com/cate1_3.png",
      is_show: 1
    },
    {
      cate_id: 6,
      parent_cate_id: 2,
      cate_name: "小说",
      cate_icon: "https://example.com/cate2_1.png",
      is_show: 1
    },
    {
      cate_id: 7,
      parent_cate_id: 2,
      cate_name: "教材教辅",
      cate_icon: "https://example.com/cate2_2.png",
      is_show: 1
    },
    {
      cate_id: 8,
      parent_cate_id: 0,
      cate_name: "其他",
      cate_icon: "https://example.com/cate2_2.png",
      is_show: 1
    }
  ];
  @Local recommendGoods: GoodsInfo[] = []
  @Local notices: string[] = [];
  @Local noticesIndex: number = 0;
  @Local selectedCategory: number = 0;
  @Local isLoading: boolean = false;
  @Local searchKeyword: string = '';
  @Local showSearchBar: boolean = false;
  @Local isRefreshing: boolean = false

  aboutToAppear(): void {
    this.loadGoodsData()
    this.loadCategory()
    this.loadNoticeList()
  }

  // 监听 token 变化
  @Monitor('tokenStorage.token')
  async onTokenChange(): Promise < void> {
    await this.loadGoodsData()
  }

  async loadGoodsData() {
    this.isLoading = true;
    this.recommendGoods = []
    try {
      let res: Result
      const params: GetUserListParams = {
        cate_id: this.selectedCategory
      }
      if (this.tokenStorage.token && this.selectedCategory === 0) {
        try {
          res = await getRecommendGoods(this.tokenStorage.userInfo.user_id, 20, 0)
          if (res.code !== 200) {
            res = await getGoods()
          }
        } catch (e) {
          res = await getGoods()
        }
      } else {
        params.cate_id = this.selectedCategory
        res = await getGoods(params);
      }
      if (res.code === 200) {
        if (this.tokenStorage.token) {
          this.recommendGoods = res.data?.filter(item => item.goods_status === 1 && item.user_id !== this.tokenStorage.userInfo.user_id) || []
        } else {
          this.recommendGoods = res.data?.filter(item => item.goods_status === 1) || []
        }
      } else {
        prompt.showDialog({ message: '获取失败' })
      }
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

  async loadCategory() {
    this.isLoading = true;
    try {
      const res: CategorResult = await getCategory();
      if (res.code === 200) {
        this.categories = res.data || []
        // console.log('11111', JSON.stringify(this.categories))
      } else {
        prompt.showDialog({ message: '获取失败' })
      }

      if (this.categories.length > 0) {
        // console.log('分类列表:', this.categories);
      } else {
        console.log('获取到的分类列表为空');
      }
    } catch (error) {
      prompt.showToast({
        message: (error as Error).message || '获取分类失败',
        duration: 2000
      });
    } finally {
      this.isLoading = false;
    }
  }

  async loadNoticeList() {
    this.isLoading = true;
    try {
      const notices = await getNoticeList();
      this.notices = notices.map(item => {
        return item.notice_title + ' ' + item.notice_content
      })
      if (notices.length > 0) {
        console.log('公告列表:', notices);
      } else {
        console.log('获取到的公告列表为空');
      }
    } catch (error) {
      prompt.showToast({
        message: (error as Error).message || '获取公告失败',
        duration: 2000
      });
      this.notices = [];
    } finally {
      this.isLoading = false;
    }
  }

  async searchGoods(): Promise < void> {
    if(!this.searchKeyword.trim()) return;

    try {
      if(this.tokenStorage.token) {
    reportUserBehavior({
      user_id: this.tokenStorage.userInfo.user_id,
      action_type: 7,
      keyword: this.searchKeyword.trim()
    }).catch(() => { })
  }
  router.pushUrl({
    url: 'pages/SearchResultPage',
    params: {
      keyword: this.searchKeyword.trim()
    }
  });
  this.searchKeyword = ''
} catch (error) {
  console.error('搜索跳转失败:', error);
}
  }

  async filterByCategory(categoryId: number): Promise < void> {
    this.selectedCategory = categoryId;
    await this.loadGoodsData();
    console.log('筛选后商品列表:', this.selectedCategory, this.recommendGoods);
  }

  async reFlash() {
    await this.loadGoodsData()
    await this.loadCategory()
    await this.loadNoticeList()
  }

//搜索栏
@Builder
buildSearchBar() {
  Row({ space: 12 }) {
    Row() {
      Image(ResourceUtil.getIconResource('search'))
        .width(16)
        .height(16)
        .fillColor(ResourceUtil.getColorResource('text_secondary'))
        .margin({ left: 12 })

      TextInput({ placeholder: '搜索闲置物品', text: this.searchKeyword })
        .placeholderColor('#999999')
        .fontSize(14)
        .layoutWeight(1)
        .backgroundColor('#00ffffff')
        .margin({ left: 8, right: 12 })
        .onChange((value: string) => {
          this.searchKeyword = value;
        })
        .onSubmit(() => {
          this.searchGoods();
        })
    }
      .layoutWeight(1)
      .height(36)
      .backgroundColor('#F5F5F5')
      .borderRadius(18)

    Button('搜索')
      .fontSize(14)
      .fontColor(Color.White)
      .backgroundColor('#007AFF')
      .borderRadius(6)
      .padding({ left: 16, right: 16 })
      .height(36)
      .onClick(() => {
        this.searchGoods();
      })
  }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor('#ffe9e774')
}

// 分类栏
@Builder
buildCategoryBar() {
  Column() {
    Scroll() {
      Row() {
        Button('全部')
          .fontSize(14)
          .fontColor(this.selectedCategory === 0 ? ResourceUtil.getColorResource('primary') : '#333333')
          // .fontColor(this.selectedCategory === 0 ? Color.White : '#333333')
          // .backgroundColor(this.selectedCategory === 0 ? ResourceUtil.getColorResource('primary') : ResourceUtil.getColorResource('background'))
          .backgroundColor(this.selectedCategory === 0 ? ResourceUtil.getColorResource('background') : '#00ffffff')
          .borderRadius({ topLeft: 6, topRight: 6, bottomLeft: 0, bottomRight: 0 })
          .padding({ left: 16, right: 16 })
          .onClick(() => {
            this.filterByCategory(0);
          })

        ForEach(this.categories, (category: Category) => {
          Button(category.cate_name)
            .fontSize(14)
            .fontColor(this.selectedCategory === category.cate_id ? ResourceUtil.getColorResource('primary') : '#333333')
            .backgroundColor(this.selectedCategory === category.cate_id ? ResourceUtil.getColorResource('background') : '#00ffffff')
            .borderRadius({ topLeft: 6, topRight: 6, bottomLeft: 0, bottomRight: 0 })
            .padding({ left: 16, right: 16 })
            .onClick(() => {
              this.filterByCategory(category.cate_id);
            })
        })
      }
        .padding({ left: 10, right: 10 })
        .backgroundColor('#ffe9e774')
      // .border({
      //   width: {bottom: 1},
      //   color: '#ff606060'
      // })
    }
      .width('100%')
      .scrollBar(BarState.Off)
      .scrollable(ScrollDirection.Horizontal)
      .height(40)
  }
    .backgroundColor(Color.White)
    .shadow({ radius: 2, color: '#00000010' })
    .padding({ top: 0, bottom: 0 })
}

// 公告栏
@Builder
buildNoticeBar() {
  if (this.notices.length > 0) {
    Column() {
      Row({ space: 8 }) {
        Image($r('app.media.notice'))
          .width(16)
          .height(16)
          .fillColor('#FF6B35')

        Text('平台公告')
          .fontSize(12)
          .fontColor('#FF6B35')
          .fontWeight(FontWeight.Medium)

        this.SingleText()
      }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    }
      .backgroundColor('#FFF5F5')
      .border({ width: 1, color: '#FFE5E5', style: BorderStyle.Solid })
  }
}

@Builder
SingleText() {
  Scroll(this.scroller) {
    Row() {
      Text(this.notices[this.noticesIndex])
        .fontSize(14)
    }
  }
    .layoutWeight(1)
    .scrollable(ScrollDirection.Horizontal)
    .enableScrollInteraction(false)
    .scrollBar(BarState.Off)
    .onAppear(() => {
      // 延迟执行，确保 Scroll 组件初始化完成
      setTimeout(() => {
        this.handleScroll();
      }, 100);
    })
    .onDisAppear(() => {
      // 页面消失时清理定时器
      if (this.scrollTimer) {
        clearInterval(this.scrollTimer as number);
        this.scrollTimer = null;
      }
    })
}

  private scrollTimer: number | null = null;
  private readonly SCROLL_STEP: number = 50;
  private readonly SCROLL_DURATION: number = 1000;
  private readonly INTERVAL_DELAY: number = 1000;

// 滚动处理方法
handleScroll() {
  // 清理已有定时器
  if (this.scrollTimer) {
    clearInterval(this.scrollTimer as number);
    this.scrollTimer = null;
  }

  this.scrollTimer = setInterval(() => {
    try {
      // 1. 获取当前滚动位置并做空值校验
      const curOffset = this.scroller.currentOffset();
      if (!curOffset) return; // 空值保护

      // 2. 计算新的滚动位置
      const newXOffset = curOffset.xOffset + this.SCROLL_STEP;

      // 3. 执行滚动
      this.scroller.scrollTo({
        xOffset: newXOffset,
        yOffset: curOffset.yOffset,
        animation: {
          duration: this.SCROLL_DURATION,
          curve: Curve.Linear
        }
      });

      // 4. 检查是否滚动到末尾
      setTimeout(() => {
        if (this.scroller.isAtEnd()) {
          // 重置到起始位置
          this.scroller.scrollTo({
            xOffset: 0,
            yOffset: 0,
            animation: { duration: 0 }
          });
          // 切换到下一条公告
          this.noticesIndex = (this.noticesIndex + 1) % this.notices.length;
        }
      }, this.SCROLL_DURATION);

    } catch (error) {
      console.error('滚动处理异常:', error);
      // 异常时清理定时器
      if (this.scrollTimer) {
        clearInterval(this.scrollTimer as number);
        this.scrollTimer = null;
      }
    }
  }, this.INTERVAL_DELAY);
}

// 商品栏
@Builder
buildGoodsWaterFlow() {
  Refresh({ refreshing: $$this.isRefreshing }) {
    if (this.isLoading && this.recommendGoods.length === 0) {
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
    } else if (this.recommendGoods.length === 0) {
      Column() {
        Image($r('app.media.null'))
          .width(120)
          .height(120)
          .fillColor('#CCCCCC')
        Text('暂无商品')
          .fontSize(16)
          .fontColor('#999999')
          .margin({ top: 16 })
        Text('快去发布你的闲置物品吧')
          .fontSize(14)
          .fontColor('#CCCCCC')
          .margin({ top: 8 })
      }
        .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
    } else {
      Grid() {
        ForEach(this.recommendGoods, (goods: GoodsInfo) => {
          GridItem() {
            this.buildGoodsItem(goods)
          }
        })
      }
        .columnsTemplate('1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .layoutWeight(1)
    }
  }
    .onRefreshing(async () => {
    await this.reFlash()
    setTimeout(() => {
      this.isRefreshing = false;
    }, 500)
  })
    .refreshOffset(64)
    .pullToRefresh(true)
    .layoutWeight(1)

}

//商品
@Builder
buildGoodsItem(goods: GoodsInfo) {
  Column({ space: 8 }) {
    Stack() {
      Image(goods.goods_pic.split(',')[0])
        .width('100%')
        .height(120)
        .objectFit(ImageFit.Cover)
        .borderRadius(8)
      if (goods.goods_new_level < 4) {
        // 修复：三元表达式格式优化（无逻辑错误，仅格式规范）
        Text(goods.goods_new_level === 3 ? '95新' : (goods.goods_new_level === 1 ? '全新' : '99新'))
          .fontSize(10)
          .fontColor(Color.White)
          .backgroundColor('#FF3B30')
          .borderRadius(4)
          .padding({ left: 4, right: 4, top: 2, bottom: 2 })
          .position({ x: 8, y: 8 })
      }
    }
      .width('100%')
      .aspectRatio(1)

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

      Blank()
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
      .layoutWeight(1)
  }
    .width('100%')
    .height(250)
    .padding(8)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({ radius: 2, color: '#00000010' })
    .onClick(() => {
      router.pushUrl({
        url: 'pages/GoodsDetailPage',
        params: { goods: JSON.stringify(goods) as string }
      });
    })
}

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

build() {
  Column() {
    this.buildSearchBar()
    this.buildCategoryBar()
    this.buildNoticeBar()
    this.buildGoodsWaterFlow()
  }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
}
}
