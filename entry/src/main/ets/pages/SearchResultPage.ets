import { prompt, router } from '@kit.ArkUI';
import { ResourceUtil } from '../utils/ResourceUtil';
import { GetUserListParams, GoodsInfo } from '../models/global'
import { getGoods } from '../services/ApiService';

// 筛选条件接口
interface FilterCondition {
  minPrice?: number;
  maxPrice?: number;
  isNew?: number;
  sortBy?: 'time' | 'price' | 'popularity';
  sortOrder?: 'asc' | 'desc';
}

// 路由参数接口
interface RouterParams {
  keyword?: string;
  goodsList?: GoodsInfo[];
}

// 搜索配置选项接口
interface Options {
  caseSensitive?: boolean;   // 是否区分大小写
  exactMatch?: boolean;      // 是否精确匹配
  multiKeyword?: boolean;    // 是否多关键词搜索（空格分隔）
}

interface Result {
  code: number,
  message: string,
  data?: GoodsInfo[]
}

/**
 * 通用搜索工具类
 * 仅支持搜索GoodsInfo类型对象中字符串类型的字段
 */
class SearchHelper {
  /**
   * 通用搜索方法（适配GoodsInfo数组）
   * @param items 待搜索的商品数组
   * @param keyword 搜索关键词
   * @param fields 需要搜索的字段列表（仅支持字符串类型字段）
   * @param options 搜索配置项
   * @returns 匹配的商品数组
   */
  static search(
    items: GoodsInfo[],
    keyword: string,
    fields: Array<'goods_name' | 'goods_desc' | 'exchange_want'>, // 显式指定支持的字符串字段
    options?: Options
  ): GoodsInfo[] {
    // 空关键词返回原数组（浅拷贝避免修改原数据）
    if (!keyword.trim()) {
      const result: GoodsInfo[] = [];
      for (let i = 0; i < items.length; i++) {
        result.push(items[i]);
      }
      return result;
    }

    // 解析配置项（替换解构赋值，适配ArkTS）
    const caseSensitive: boolean = options?.caseSensitive ?? false;
    const multiKeyword: boolean = options?.multiKeyword ?? false;
    const exactMatch: boolean = options?.exactMatch ?? false;

    // 拆分多关键词（按空格分割，过滤空值）
    let searchTerms: string[] = [];
    if (multiKeyword) {
      const splitTerms = keyword.trim().split(/\s+/);
      searchTerms = [];
      for (let i = 0; i < splitTerms.length; i++) {
        const term = splitTerms[i];
        if (term.length > 0) {
          searchTerms.push(term);
        }
      }
    } else {
      searchTerms = [keyword.trim()];
    }

    // 关键词归一化（统一转小写，区分大小写时不处理）
    let normalizedTerms: string[] = [];
    if (caseSensitive) {
      normalizedTerms = searchTerms;
    } else {
      normalizedTerms = [];
      for (let i = 0; i < searchTerms.length; i++) {
        normalizedTerms.push(searchTerms[i].toLowerCase());
      }
    }

    // 过滤匹配项（完全基于GoodsInfo类型，无never错误）
    const matchedItems: GoodsInfo[] = [];
    for (let i = 0; i < items.length; i++) {
      const item = items[i];
      let isAllTermsMatched = true;

      // 检查所有关键词是否匹配
      for (let j = 0; j < normalizedTerms.length; j++) {
        const term = normalizedTerms[j];
        let isFieldMatched = false;

        // 检查当前关键词是否匹配任意字段
        for (let k = 0; k < fields.length; k++) {
          const field = fields[k];
          let fieldValue: string = ''; // 显式声明为字符串

          // 逐个处理支持的字段，确保类型安全
          if (field === 'goods_name') {
            fieldValue = item.goods_name;
          } else if (field === 'goods_desc') {
            fieldValue = item.goods_desc;
          } else if (field === 'exchange_want') {
            // 处理null值，转为空字符串
            fieldValue = item.exchange_want ?? '';
          }

          // 字段值归一化（此时fieldValue必为字符串，无never错误）
          const normalizedValue = caseSensitive ? fieldValue : fieldValue.toLowerCase();

          // 匹配逻辑（精确/模糊）
          if (exactMatch) {
            if (normalizedValue === term) {
              isFieldMatched = true;
              break;
            }
          } else {
            if (normalizedValue.includes(term)) {
              isFieldMatched = true;
              break;
            }
          }
        }

        // 任意关键词不匹配则跳过当前item
        if (!isFieldMatched) {
          isAllTermsMatched = false;
          break;
        }
      }

      // 所有关键词都匹配则加入结果
      if (isAllTermsMatched) {
        matchedItems.push(item);
      }
    }

    return matchedItems;
  }
}

@Entry
@ComponentV2
export struct SearchResultPage {
  @Local searchResults: GoodsInfo[] = [];
  // @Local goodsList: GoodsInfo[] = [];
  @Local isLoading: boolean = false;
  @Local hasMore: boolean = true;
  @Local keyword: string = '';
  @Local categoryId: number = 0;
  @Local filterCondition: FilterCondition = {
    minPrice: undefined,
    maxPrice: undefined,
    isNew: undefined,
    sortBy: undefined,
    sortOrder: undefined
  };
  @Local showFilterPanel: boolean = false;
  @Local maxPrice: string = '0'
  @Local minPrice: string = '0'
  @Local isNew: number = 0
  @Local sortOrder: number = 0
  @Local isArrow: boolean = true

  // 路由参数
  @Local params: RouterParams = router.getParams() as RouterParams;

  aboutToAppear(): void {
    this.keyword = this.params.keyword || '';
    // this.goodsList = this.params.goodsList || [];
    this.searchGoods();
  }

  //筛选
  async searchGoods(){
    this.searchResults = []
    if (this.isLoading) return;
    this.isLoading = true;
    const params: GetUserListParams = {
      name: ''
    }
    // this.searchResults = SearchHelper.search(
    //   this.goodsList,
    //   this.keyword,
    //   ['goods_name', 'goods_desc'],
    //   { caseSensitive: false, exactMatch: false }
    // );

    params.name = this.keyword
    const res: Result = await getGoods(params)
    if (res.code === 200) {
      this.searchResults = res.data || []
    }

    const minPrice = Number(this.minPrice) || 0; // 空值/非数字转为0
    const maxPrice = Number(this.maxPrice) || 0;
    const originalList = [...this.searchResults];

    if (maxPrice > 0 && minPrice === 0) {
      // 仅选最高价：价格 ≤ 最大值
      this.searchResults = originalList.filter(item => item.goods_price <= maxPrice);
    } else if (maxPrice === 0 && minPrice > 0) {
      // 仅选最低价：价格 ≥ 最小值
      this.searchResults = originalList.filter(item => item.goods_price >= minPrice);
    } else if (maxPrice > 0 && minPrice > 0) {
      // 价格区间：先校验最大值≥最小值，再筛选
      if (maxPrice >= minPrice) {
        this.searchResults = originalList.filter(item =>
          item.goods_price >= minPrice && item.goods_price <= maxPrice
        );
      } else {
        prompt.showToast({ message: '最高价不能小于最低价', duration: 2000 });
        this.searchResults = []; // 或 this.searchResults = originalList;
      }
    } else {
      this.searchResults = originalList;
    }

    if (this.isNew > 0) {
      if (this.isNew === 1) {
        this.searchResults = this.searchResults.filter(item => item.goods_new_level === 1)
      } else {
        this.searchResults = this.searchResults.filter(item => item.goods_new_level > 1)
      }
    }
    if (this.sortOrder > 0) {
      if (this.sortOrder === 1) {
        this.searchResults = [...this.searchResults].sort((a, b) => {
          return this.isArrow ? new Date(b.create_time).getTime() - new Date(a.create_time).getTime() : new Date(a.create_time).getTime() - new Date(b.create_time).getTime();
        });
      } else if (this.sortOrder === 2) {
        this.searchResults = [...this.searchResults].sort((a, b) => this.isArrow ? b.goods_price - a.goods_price : a.goods_price - b.goods_price)
      } else {
        this.searchResults = [...this.searchResults].sort((a, b) => this.isArrow ? b.browse_count - a.browse_count : a.browse_count - b.browse_count)
      }
    }
    this.isLoading = false;
  }

  // 重置筛选条件
  resetFilter(): void {
    this.maxPrice = '0'
    this.minPrice = '0'
    this.isNew = 0
    this.sortOrder = 0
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

        TextInput({ placeholder: '搜索闲置物品', text: this.keyword })
          .placeholderColor('#999999')
          .fontSize(14)
          .layoutWeight(1)
          .backgroundColor('#00ffffff')
          .margin({ left: 8, right: 12 })
          .onChange((value: string) => {
            this.keyword = value;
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
      .padding({ left: 16, right: 16 })
      .backgroundColor(Color.White)
  }

  // 头部
  @Builder
  buildHeader() {
    Row() {
      // 返回按钮
      Button() {
        Image($r('app.media.back'))
          .width(24)
          .height(24)
          .fillColor('#333333')
      }
      .backgroundColor(Color.Transparent)
        .onClick(() => {
          router.back();
        })
      this.buildSearchBar()
    }
    .width('100%')
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      .backgroundColor(Color.White)
  }

  // 筛选栏
  @Builder
  buildFilterBar() {
    Row({ space: 8 }) {
      this.buildFilterButton('时间', 1)
      this.buildFilterButton('价格', 2)
      this.buildFilterButton('人气', 3)

      // 排序方向
      Button() {
        Image($r(this.isArrow ? 'app.media.arrow_down' : 'app.media.arrow_up'))
          .width(16)
          .height(16)
          .fillColor('#666666')
      }
      .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.isArrow = !this.isArrow
          this.searchGoods();
        })

      Blank()
      // 筛选按钮
      Button() {
        Image($r('app.media.screen'))
          .width(24)
          .height(24)
          .fillColor('#666666')
      }
      .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.showFilterPanel = true;
        })
    }
    .width('100%')
      .padding({ left: 16, right: 16 })
      .backgroundColor(Color.White)
  }

  @Builder
  buildFilterButton(title: string, sortOrder: number) {
    Button(title)
      .fontSize(14)
      .fontColor(this.sortOrder === sortOrder ? '#007AFF' : '#666666')
      .backgroundColor(Color.Transparent)
      .border({
        width: this.sortOrder === sortOrder ? 1 : 0,
        color: '#007AFF',
        style: BorderStyle.Solid
      })
      .borderRadius(6)
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .onClick(() => {
        this.sortOrder = sortOrder
        this.searchGoods();
      })
  }

  // 搜索结果
  @Builder
  buildResults() {
    if (this.isLoading && this.searchResults.length === 0) {
      Column() {
        LoadingProgress()
          .width(40)
          .height(40)
        Text('搜索中...')
          .fontSize(14)
          .fontColor('#666666')
          .margin({ top: 12 })
      }
      .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
    } else if (this.searchResults.length === 0) {
      Column() {
        Image($r('app.media.null'))
          .width(120)
          .height(120)
          .fillColor('#CCCCCC')
        Text('暂无搜索结果')
          .fontSize(16)
          .fontColor('#999999')
          .margin({ top: 16 })
        Text('换个关键词试试')
          .fontSize(14)
          .fontColor('#CCCCCC')
          .margin({ top: 8 })
      }
      .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
    } else {
      // 使用Grid替代WaterFlow
      Grid() {
        ForEach(this.searchResults, (goods: GoodsInfo) => {
          GridItem() {
            this.buildGoodsItem(goods)
          }
        }, (goods: GoodsInfo) => goods.goods_id.toString())
      }
      .columnsTemplate('1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .layoutWeight(1)
        .onReachEnd(() => {
          // this.loadMore();
        })
    }
  }

  @Builder
  buildGoodsItem(goods: GoodsInfo) {
    Column({ space: 8 }) {
      // 商品图片
      Stack() {
        Image(goods.goods_pic)
          .width('100%')
          .height(120)
          .objectFit(ImageFit.Cover)
          .borderRadius(8)

        // 新品标签
        if (goods.goods_type === 1) {
          Text('全新')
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
          Text(`¥${goods.goods_price}`)
            .fontSize(16)
            .fontColor('#FF3B30')
            .fontWeight(FontWeight.Bold)

          // if (goods.goods_original_price && goods.goods_original_price > goods.goods_price) {
          //   Text(`¥${goods.goods_original_price.toFixed(2)}`)
          //     .fontSize(12)
          //     .fontColor('#999999')
          //     .decoration({ type: TextDecorationType.LineThrough })
          //     .margin({ left: 4 })
          // }

          Blank()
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

  // 筛选面板
  @Builder
  buildFilterPanel() {
    if (this.showFilterPanel) {
      Column() {
        // 遮罩层
        Blank()
          .backgroundColor('#2a5b5b5b')
          .onClick(() => {
            this.showFilterPanel = false;
          })

        // 筛选面板
        Column({ space: 16 }) {
          Text('筛选条件')
            .fontSize(18)
            .fontColor('#333333')
            .fontWeight(FontWeight.Bold)

          Scroll() {
            Column({ space: 16 }) {
              // 价格范围
              this.buildPriceFilter()

              // 新旧程度
              this.buildConditionFilter()

              // 排序方式
              this.buildSortFilter()
            }
          }
          .scrollBar(BarState.Off)
            .layoutWeight(1)

          // 操作按钮
          Row({ space: 12 }) {
            Button('重置')
              .fontSize(16)
              .fontColor('#666666')
              .backgroundColor('#F5F5F5')
              .borderRadius(8)
              .layoutWeight(1)
              .height(44)
              .onClick(() => {
                this.resetFilter();
              })

            Button('确定')
              .fontSize(16)
              .fontColor(Color.White)
              .backgroundColor('#007AFF')
              .borderRadius(8)
              .layoutWeight(1)
              .height(44)
              .onClick(() => {
                this.searchGoods();
                this.showFilterPanel = false;
              })
          }
          .width('100%')
        }
        .width('90%')
          .height(400)
          .backgroundColor(Color.White)
          .borderRadius(12)
          .padding(16)
          .alignSelf(ItemAlign.Center)
      }
      .width('100%')
        .height('100%')
        .position({ x: 0, y: 0 })
        .justifyContent(FlexAlign.Center)
    }
  }

  // 价格范围
  @Builder
  buildPriceFilter() {
    Column({ space: 8 }) {
      Text('价格范围')
        .fontSize(16)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)

      Row({ space: 12 }) {
        TextInput({ placeholder: '最低价', text: this.minPrice })
          .placeholderColor('#999999')
          .fontSize(14)
          .layoutWeight(1)
          .height(36)
          .backgroundColor('#F5F5F5')
          .borderRadius(6)
          .padding(8)
          .type(InputType.NUMBER_DECIMAL)
          .onChange((value: string) => {
            this.minPrice = value
          })

        Text('-')
          .fontSize(14)
          .fontColor('#666666')

        TextInput({ placeholder: '最高价', text: this.maxPrice })
          .placeholderColor('#999999')
          .fontSize(14)
          .layoutWeight(1)
          .height(36)
          .backgroundColor('#F5F5F5')
          .borderRadius(6)
          .padding(8)
          .type(InputType.NUMBER_DECIMAL)
          .onChange((value: string) => {
            this.maxPrice = value
          })
      }
    }
  }

  // 新旧程度
  @Builder
  buildConditionFilter() {
    Column({ space: 8 }) {
      Text('新旧程度')
        .fontSize(16)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)

      Row({ space: 12 }) {
        Button('全部')
          .fontSize(14)
          .fontColor(this.isNew === 0 ? Color.White : '#333333')
          .backgroundColor(this.isNew === 0 ? '#007AFF' : '#F5F5F5')
          .borderRadius(6)
          .layoutWeight(1)
          .height(36)
          .onClick(() => {
            this.isNew = 0
          })

        Button('全新')
          .fontSize(14)
          .fontColor(this.isNew === 1 ? Color.White : '#333333')
          .backgroundColor(this.isNew === 1 ? '#007AFF' : '#F5F5F5')
          .borderRadius(6)
          .layoutWeight(1)
          .height(36)
          .onClick(() => {
            this.isNew = 1
          })

        Button('二手')
          .fontSize(14)
          .fontColor(this.isNew === 2 ? Color.White : '#333333')
          .backgroundColor(this.isNew === 2 ? '#007AFF' : '#F5F5F5')
          .borderRadius(6)
          .layoutWeight(1)
          .height(36)
          .onClick(() => {
            this.isNew = 2
          })
      }
    }
  }

  // 排序方式
  @Builder
  buildSortFilter() {
    Column({ space: 8 }) {
      Text('排序方式')
        .fontSize(16)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)

      Row({ space: 12 }) {
        Button('时间')
          .fontSize(14)
          .fontColor(this.sortOrder === 1 ? Color.White : '#333333')
          .backgroundColor(this.sortOrder === 1 ? '#007AFF' : '#F5F5F5')
          .borderRadius(6)
          .layoutWeight(1)
          .height(36)
          .onClick(() => {
            this.sortOrder = 1;
          })

        Button('价格')
          .fontSize(14)
          .fontColor(this.sortOrder === 2 ? Color.White : '#333333')
          .backgroundColor(this.sortOrder === 2 ? '#007AFF' : '#F5F5F5')
          .borderRadius(6)
          .layoutWeight(1)
          .height(36)
          .onClick(() => {
            this.sortOrder = 2
          })

        Button('人气')
          .fontSize(14)
          .fontColor(this.sortOrder === 3 ? Color.White : '#333333')
          .backgroundColor(this.sortOrder === 3 ? '#007AFF' : '#F5F5F5')
          .borderRadius(6)
          .layoutWeight(1)
          .height(36)
          .onClick(() => {
            this.sortOrder = 3
          })
      }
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

  build() {
    Stack() {
      Column() {
        // 头部
        this.buildHeader()

        // 筛选栏
        this.buildFilterBar()

        // 搜索结果
        this.buildResults()
      }
      .width('100%')
        .height('100%')
        .backgroundColor('#F5F5F5')

      // 筛选面板
      this.buildFilterPanel()
    }
    .width('100%')
      .height('100%')
  }
}