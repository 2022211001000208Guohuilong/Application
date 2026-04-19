import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { getGoods, incrementBrowseCount } from '../../services/ApiService';
import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { GetUserListParams, GoodsInfo } from '../../models/global'
import { TokenStorage } from '../../stores/User';

/**
 * 计算地球表面两点经纬度之间的球面距离（Haversine公式）
 * @param lat1 点1纬度（十进制，如39.9042）
 * @param lng1 点1经度（十进制，如116.4074）
 * @param lat2 点2纬度
 * @param lng2 点2经度
 * @returns 两点距离（单位：米/m，整数，精确到1米）
 */
export function calculateDistance(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number
): number {
  // 核心修改：地球半径改为 6371000 米（原6371千米）
  const EARTH_RADIUS = 6371000.0;

  // 1. 将角度转换为弧度（鸿蒙Math库与标准JS一致）
  const radLat1 = Math.PI * lat1 / 180.0;
  const radLng1 = Math.PI * lng1 / 180.0;
  const radLat2 = Math.PI * lat2 / 180.0;
  const radLng2 = Math.PI * lng2 / 180.0;

  // 2. 计算经纬度差值
  const deltaLat = radLat2 - radLat1;
  const deltaLng = radLng2 - radLng1;

  // 3. Haversine核心公式
  const a =
    Math.sin(deltaLat / 2) * Math.sin(deltaLat / 2) +
      Math.cos(radLat1) * Math.cos(radLat2) *
      Math.sin(deltaLng / 2) * Math.sin(deltaLng / 2);

  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

  // 4. 计算最终距离（米），四舍五入到整数（精确到1米）
  const distanceInMeter = EARTH_RADIUS * c;

  // 保留整数（精确到米），避免小数位干扰展示
  return Math.round(distanceInMeter);
}

// 搜索配置选项接口
interface Options {
  caseSensitive?: boolean;   // 是否区分大小写
  exactMatch?: boolean;      // 是否精确匹配
  multiKeyword?: boolean;    // 是否多关键词搜索（空格分隔）
}

/**
 * 通用搜索工具类
 * 仅支持搜索GoodsInfo类型对象中字符串类型的字段
 */
class SearchHelper {
  /**
   * 通用搜索方法（适配GoodsInfo数组）
   * @param items 待搜索的商品数组
   * @param searchKeyword 搜索关键词
   * @param fields 需要搜索的字段列表（仅支持字符串类型字段）
   * @param options 搜索配置项
   * @returns 匹配的商品数组
   */
  static search(
    items: GoodsInfo[],
    searchKeyword: string,
    fields: Array<'goods_name' | 'goods_desc' | 'exchange_want'>, // 显式指定支持的字符串字段
    options?: Options
  ): GoodsInfo[] {
    // 空关键词返回原数组（浅拷贝避免修改原数据）
    if (!searchKeyword.trim()) {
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
      const splitTerms = searchKeyword.trim().split(/\s+/);
      searchTerms = [];
      for (let i = 0; i < splitTerms.length; i++) {
        const term = splitTerms[i];
        if (term.length > 0) {
          searchTerms.push(term);
        }
      }
    } else {
      searchTerms = [searchKeyword.trim()];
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

interface Result{
  code:number,
  message: string,
  data?: GoodsInfo[]
}

@Entry
@ComponentV2
export struct NearbyPage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local nearbyGoods: GoodsInfo[] = [];
  @Local isLoading: boolean = false;
  @Local searchKeyword: string = '';
  @Local recommendGoods: GoodsInfo[] = []
  @Local selectedCategory: number = 0;
  @Local user_lng: number = 0
  @Local user_lat: number = 0
  @Local myLocation: string = ''
  @Local maxPrice: string = '0'
  @Local minPrice: string = '0'
  @Local isNew: number = 0
  @Local sortOrder: number = 0
  @Local isArrow: boolean = true
  @Local showFilterPanel: boolean = false;
  @Local distance: number = 100;
  @Local isSort: boolean = false;

  // 检查位置权限
  async checkLocationPermission(): Promise<boolean> {
    try {
      // 检查位置服务是否开启
      const isLocationEnabled = await geoLocationManager.isLocationEnabled();
      if (!isLocationEnabled) {
        prompt.showToast({
          message: '请先开启设备位置服务',
          duration: 2000
        });
        return false;
      }

      // 权限检查 - 这里假设权限已经在应用启动时申请
      // 实际应用中应该在Ability中申请权限
      return true;
    } catch (error) {
      console.error('检查位置权限失败:', error);
      return false;
    }
  }

  // 获取当前位置
  async getCurrentLocation(): Promise<void> {
    this.isLoading = true
    try {
      // 检查权限
      const hasPermission = await this.checkLocationPermission();
      if (!hasPermission) {
        prompt.showToast({
          message: '位置权限获取失败，请授权位置权限',
          duration: 2000
        });
        return;
      }

      // 获取当前位置
      const requestInfo: geoLocationManager.LocationRequest = {
        priority: geoLocationManager.LocationRequestPriority.FIRST_FIX,
        scenario: geoLocationManager.LocationRequestScenario.UNSET,
        timeInterval: 1,
        distanceInterval: 0,
        maxAccuracy: 0
      };

      const location = await geoLocationManager.getCurrentLocation(requestInfo);

      if (location) {
        // 更新经纬度
        this.user_lng = location.longitude;
        this.user_lat = location.latitude;
        console.log('更新经纬度',this.user_lng, this.user_lat )

        // 获取位置名称（逆地理编码）
        await this.getLocationName(location.latitude, location.longitude);

        // prompt.showToast({
        //   message: '位置获取成功',
        //   duration: 1000
        // });
      }
    } catch (error) {
      const err = error as BusinessError;
      console.error('获取位置失败:', err);
      prompt.showToast({
        message: '获取位置失败，请检查位置服务是否开启',
        duration: 2000
      });
    } finally {
      this.isLoading = false
    }
  }

  // 获取位置名称（逆地理编码）
  async getLocationName(latitude: number, longitude: number): Promise<void> {
    try {
      const request: geoLocationManager.ReverseGeoCodeRequest = {
        locale: 'zh',
        country: 'CN',
        latitude: latitude,
        longitude: longitude,
        maxItems: 1
      };

      const addresses = await geoLocationManager.getAddressesFromLocation(request);
      console.log('更新经纬度1', addresses[0].subLocality)

      if (addresses && addresses.length > 0) {
        const address = addresses[0];
        // 优先使用详细地址，如果没有则使用行政区信息
        if (address.placeName) {
          this.myLocation = address.placeName;
        } else if (address.locality && address.subLocality) {
          this.myLocation = `${address.locality} ${address.subLocality}`;
        } else if (address.locality) {
          this.myLocation = address.locality;
        } else {
          this.myLocation = '未知位置';
        }
      } else {
        this.myLocation = '未知位置';
      }
    } catch (error) {
      console.error('获取位置名称失败:', error);
      this.myLocation = '未知位置';
    }

    console.log('更新经纬度', this.myLocation)
  }

  async aboutToAppear(): Promise<void> {
    await this.loadGoodsData()
    // 先获取位置，然后应用筛选
    await this.getCurrentLocation();
    this.nearbyGoods = this.distanceSort(this.isSort, this.recommendGoods);
    // const distance = calculateDistance(beijingLat, beijingLng, shanghaiLat, shanghaiLng);
  }
  // 监听 token 变化
  @Monitor('tokenStorage.token')
  async onTokenChange(): Promise<void> {
    await this.loadGoodsData()
  }

  async loadGoodsData() {
    this.isLoading = true;
    this.recommendGoods = []
    const params: GetUserListParams = {
      cate_id: this.selectedCategory
    }
    const res: Result = await getGoods(params);
    if (res.code === 200) {
      this.recommendGoods = res.data?.filter(item => item.user_id !== this.tokenStorage.userId && item.goods_status === 1) || []
      this.nearbyGoods = this.distanceSort(this.isSort, this.recommendGoods);
    } else {
      prompt.showToast({
        message: res.message,
        duration: 2000
      });
    }
    this.isLoading = false;
  }

  //筛选
  async searchGoods(){
    if (this.isLoading) return;
    this.isLoading = true;
    const params: GetUserListParams = {
      name: ''
    }
    try {
      // 1. 从原始数据开始筛选
      let filteredList = [...this.recommendGoods];

      // 2. 关键词搜索
      if (this.searchKeyword.trim()) {
        // filteredList = SearchHelper.search(
        //   filteredList,
        //   this.searchKeyword,
        //   ['goods_name', 'goods_desc'],
        //   { caseSensitive: false, exactMatch: false }
        // );
        params.name = this.searchKeyword
        const res: Result = await getGoods(params)
        if (res.code === 200) {
          filteredList = res.data || []
        }
      }

      // 3. 价格筛选
      const minPrice = Number(this.minPrice) || 0;
      const maxPrice = Number(this.maxPrice) || 0;

      if (maxPrice > 0 && minPrice > 0) {
        // 价格区间
        if (maxPrice >= minPrice) {
          filteredList = filteredList.filter(item =>
          item.goods_price >= minPrice && item.goods_price <= maxPrice
          );
        } else {
          prompt.showToast({ message: '最高价不能小于最低价', duration: 2000 });
          this.isLoading = false;
          return;
        }
      } else if (maxPrice > 0) {
        // 仅最高价
        filteredList = filteredList.filter(item => item.goods_price <= maxPrice);
      } else if (minPrice > 0) {
        // 仅最低价
        filteredList = filteredList.filter(item => item.goods_price >= minPrice);
      }

      // 4. 新旧程度筛选
      if (this.isNew === 1) {
        filteredList = filteredList.filter(item => item.goods_new_level === 1);
      } else if (this.isNew === 2) {
        filteredList = filteredList.filter(item => item.goods_new_level > 1);
      }

      // 5. 距离筛选（必须先计算距离再排序）
      if (this.isSort) {
        filteredList = filteredList.filter(item => {
          const distance = calculateDistance(
            this.user_lat,
            this.user_lng,
            item.goods_lat,
            item.goods_lng
          );
          return distance < this.distance * 1000;
        });
      }

      // 6. 距离排序（始终按距离排序）
      if (this.sortOrder === 1) {
        filteredList = [...filteredList].sort((a, b) => {
          const distanceA = calculateDistance(
            this.user_lat,
            this.user_lng,
            a.goods_lat,
            a.goods_lng
          );
          const distanceB = calculateDistance(
            this.user_lat,
            this.user_lng,
            b.goods_lat,
            b.goods_lng
          );
          return distanceA - distanceB;
        });
      }

      // 7. 其他排序（在距离排序基础上进行二级排序）
      if (this.sortOrder === 1) {
        // 时间排序
        filteredList = [...filteredList].sort((a, b) => {
          if (this.isArrow) {
            return new Date(b.create_time).getTime() - new Date(a.create_time).getTime();
          } else {
            return new Date(a.create_time).getTime() - new Date(b.create_time).getTime();
          }
        });
      } else if (this.sortOrder === 2) {
        // 价格排序
        filteredList = [...filteredList].sort((a, b) => {
          if (this.isArrow) {
            return b.goods_price - a.goods_price;
          } else {
            return a.goods_price - b.goods_price;
          }
        });
      } else if (this.sortOrder === 3) {
        // 人气排序
        filteredList = [...filteredList].sort((a, b) => {
          if (this.isArrow) {
            return b.browse_count - a.browse_count;
          } else {
            return a.browse_count - b.browse_count;
          }
        });
      }

      // 8. 更新结果
      this.nearbyGoods = filteredList;

    } catch (error) {
      console.error('搜索失败:', error);
      prompt.showToast({
        message: '搜索失败，请重试',
        duration: 2000
      });
    } finally {
      this.isLoading = false;
    }
  }

  //距离筛选
  distanceSort(isSort: boolean, goodsList: GoodsInfo[]): GoodsInfo[] {
    let list = goodsList.sort((a, b) => {
      return calculateDistance(this.user_lat, this.user_lng, a.goods_lat, a.goods_lng) - calculateDistance(this.user_lat, this.user_lng, b.goods_lat, b.goods_lng)
    })

    if (isSort) {
      list = list.filter(item => calculateDistance(this.user_lat, this.user_lng, item.goods_lat, item.goods_lng) < this.distance * 1000)
      // console.log('11111', calculateDistance(this.user_lat, this.user_lng, list[0].goods_lat, list[0].goods_lng))
    }
    return list
  }

  // 重置筛选条件
  resetFilter(): void {
    this.maxPrice = '0'
    this.minPrice = '0'
    this.isNew = 0
    this.sortOrder = 0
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
              // Text(`距离 ${this.isSort? this.distance + ' 公里': ''}`)
              Text(`距离`)
                .fontSize(16)
                .fontColor('#333333')
                .fontWeight(FontWeight.Medium)
              Slider({
                value: this.distance,
                min: 1,
                max: 100,
                style: SliderStyle.OutSet,
              })
                .width('100%')
                .margin({ top: 20, bottom: 15 })
                .onChange((value: number) => {
                  this.distance = value;
                }).showTips(true, `${this.distance === 1? '<1' : this.distance}km`)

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
                this.isSort = false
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
                this.isSort = true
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
        Button('距离')
          .fontSize(14)
          .fontColor(this.sortOrder === 0 ? Color.White : '#333333')
          .backgroundColor(this.sortOrder === 0 ? '#007AFF' : '#F5F5F5')
          .borderRadius(6)
          .layoutWeight(1)
          .height(36)
          .onClick(() => {
            this.sortOrder = 0;
          })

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

  // 搜索栏
  @Builder
  buildSearchBar() {
    Row({ space: 12 }) {
      // 搜索框
      Row() {
        Image($r('app.media.ic_search'))
          .width(16)
          .height(16)
          .fillColor('#999999')
          .margin({ left: 12 })

        TextInput({ placeholder: '搜索附近商品', text: this.searchKeyword })
          .placeholderColor('#999999')
          .fontSize(14)
          .layoutWeight(1)
          .margin({ left: 8, right: 12 })
          .backgroundColor('#00ffffff')
          .onChange((value: string) => {
            this.searchKeyword = value;
          })
      }
      .layoutWeight(1)
      .height(36)
      .backgroundColor('#F5F5F5')
      .borderRadius(18)

      // 搜索按钮
      Button('搜索')
        .fontSize(14)
        .fontColor('#333333')
        .backgroundColor(Color.White)
        .border({ width: 1, color: '#E5E5E5' })
        .borderRadius(6)
        .padding({ left: 12, right: 12 })
        .height(36)
        .onClick(() => {
          // 搜索功能
          this.searchGoods();
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(Color.White)
  }

  //筛选栏
  @Builder
  buildLocationBar() {
    Row() {
      Row({space: 5}){
        Image($r('app.media.my_location'))
          .width(20)
        Text(this.myLocation === ''? '获取当前位置' : this.myLocation)
          .fontSize(12)
      }
      .onClick(async () => {
        this.getCurrentLocation();
        await this.loadGoodsData()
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
    .padding({ left: 16, right: 16})
    .backgroundColor(Color.White)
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
    } else if (this.nearbyGoods.length === 0) {
      Column() {
        Image($r('app.media.null'))
          .width(120)
          .height(120)
          .fillColor('#CCCCCC')
        Text('附近暂无商品')
          .fontSize(16)
          .fontColor('#999999')
          .margin({ top: 16 })
        Text('去首页看看其他商品吧')
          .fontSize(14)
          .fontColor('#CCCCCC')
          .margin({ top: 8 })
      }
      .width('100%')
      .height(200)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    } else {
      List({ space: 12 }) {
        ForEach(this.nearbyGoods, (goods: GoodsInfo) => {
          ListItem() {
            this.buildGoodsItem(goods)
          }
        }, (goods: GoodsInfo) => goods.goods_id.toString())
      }
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .layoutWeight(1)
    }
  }

  @Builder
  buildGoodsItem(goods: GoodsInfo) {
    Row({ space: 12 }) {
      // 商品图片
      Stack() {
        Image(goods.goods_pic.split(',')[0] || $r('app.media.null'))
          .width(80)
          .height(80)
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
            .position({ x: 4, y: 4 })
        }
      }

      // 商品信息
      Column({ space: 6 }) {
        Text(goods.goods_name)
          .fontSize(16)
          .fontColor('#333333')
          .fontWeight(FontWeight.Medium)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Row() {
          if (goods.goods_type === 1) {
            Text(goods.exchange_want)
              .fontSize(14)
              .fontColor('#FF3B30')
              .fontWeight(FontWeight.Bold)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          } else {
            Text(`¥${goods.goods_price}`)
              .fontSize(18)
              .fontColor('#FF3B30')
              .fontWeight(FontWeight.Bold)
          }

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
          Text(`${this.sortOrder === 1? this.formatTime(goods.create_time) : goods.browse_count + '浏览'}`)
            .fontSize(12)
            .fontColor('#999999')

          Blank()

          // 距离信息
          Text(this.formatDistance(calculateDistance(this.user_lat, this.user_lng, goods.goods_lat, goods.goods_lng)))
            .fontSize(12)
            .fontColor('#999999')
        }
        .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .shadow({ radius: 2, color: '#00000010' })
    .onClick(() => {
      // 跳转到商品详情页
      router.pushUrl({
        url: 'pages/GoodsDetailPage',
        params: { goods: JSON.stringify(goods) as string }
      });
    })
  }

  // 格式化距离
  formatDistance(distance: number): string {
    if (distance < 1000) {
      return `${distance}m`;
    } else {
      return `${(distance / 1000).toFixed(1)}km`;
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
        // 搜索栏
        this.buildSearchBar()

        //筛选栏
        this.buildLocationBar()

        // 商品列表
        this.buildGoodsList()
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