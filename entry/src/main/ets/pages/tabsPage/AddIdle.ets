import { AddGoodsParams, Category } from '../../models/global';
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import prompt from '@ohos.prompt';
import { getCategory, addGoods } from '../../services/ApiService';
import { geoLocationManager } from '@kit.LocationKit';
import { AppStorageV2, TipsDialog } from '@kit.ArkUI';
import { draftData } from '../../models/DraftData';
import { TokenStorage } from '../../stores/User';

// 位置信息接口
interface LocationInfo {
  lng: number;
  lat: number;
  address?: string;
}

interface ConditionItem {
  level: number;
  label: string;
  color: string;
}

interface GoodsTypeItem {
  type: number;
  label: string;
  icon: string;
  description: string;
}
interface CategorResult{
  code:number,
  message: string,
  data?: Category[]
}
@Entry
@ComponentV2
export struct AddIdle {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local goodsName: string = '';
  @Local goodsPrice: string = '';
  @Local exchangeWant: string = '';
  @Local goodsDescription: string = '';
  @Local selectedCategory: number = -1;
  @Local goodsNewLevel: number = 3; // 默认中等新旧程度
  @Local goodsType: number = 3; // 默认可换可卖
  @Local categories: Category[] = [];
  @Local isSubmitting: boolean = false;
  @Local isLoadDraft: boolean = false;
  @Local selectedImages: string[] = [];
  @Local currentLocation: LocationInfo = { lng: 0, lat: 0, address: '' };
  @Local locationLoading: boolean = false;
  @Local formErrors: Map<string, string> = new Map();
  @Local currentStep: number = 1; // 分步表单当前步骤
  @Local showExchangeSuggestions: boolean = false;
  @Local exchangeSuggestions: string[] = [];
  @Local hasDraftData: boolean = false; // 是否有草稿数据
  @Local avatarFile: string = '';

  // 新旧程度选项
  @Local conditionItems: ConditionItem[] = [
    { level: 1, label: '全新', color: '#52C41A' },
    { level: 2, label: '99新', color: '#73D13D' },
    { level: 3, label: '95新', color: '#95DE64' },
    { level: 4, label: '9成新', color: '#FFA940' },
    { level: 5, label: '8成新', color: '#FF7A45' },
    { level: 6, label: '8成以下', color: '#FF4D4F' }
  ];

  // 商品类型卡片选项
  @Local goodsTypeItems: GoodsTypeItem[] = [
    { type: 1, label: '只换', icon: 'app.media.ic_exchange', description: '仅支持物品交换' },
    { type: 2, label: '只卖', icon: 'app.media.ic_sell', description: '仅支持现金交易' },
    { type: 3, label: '可换可卖', icon: 'app.media.ic_both', description: '支持交换和出售' }
  ];

  // 期望交换智能提示选项
  @Local exchangeCommonItems: SelectOption[] = []

  async aboutToAppear(): Promise<void> {
    this.isLoadDraft = true
    await this.loadCategories();
    if (this.tokenStorage.token) {
      await this.getCurrentLocation();
      this.isLoadDraft = true
      this.checkDraftData(); //检查是否有草稿数据
      this.loadDraft(); // 加载草稿
    }
  }

  // 监听 token 变化
  @Monitor('tokenStorage.token')
  async onTokenChange(): Promise<void> {
    if (this.tokenStorage.token) {
      this.isLoadDraft = true
      this.loadDraft(); // 加载草稿
      this.checkDraftData(); //检查是否有草稿数据
    } else {
      this.reset()
    }
  }

  // 页面隐藏时触发 - 自动保存草稿
  onPageHide(): void {
    // console.log('添加页面隐藏，自动保存草稿');
    this.autoSaveDraft();
  }

  // 检查草稿数据状态
  checkDraftData(): void {
    this.hasDraftData = this.hasValidDraftData();
    // console.log('草稿数据状态:', this.hasDraftData ? '有草稿' : '无草稿');
  }

  // 检查是否有有效的草稿数据
  hasValidDraftData(): boolean {
    return draftData.goodsName.trim() !== '' || 
           draftData.selectedCategory !== -1 || 
           draftData.selectedImages.length > 0 ||
           draftData.exchangeWant.trim() !== '' ||
           draftData.goodsPrice.trim() !== '';
  }

  //弹窗
  dialogControllerImage: CustomDialogController = new CustomDialogController({
    builder: TipsDialog({
      content: '请检查必要输入',
      primaryButton: {
        value: '确认',
        action: () => {
          console.info('Callback when the first button is clicked')
        },
      },
      onCheckedChange: () => {
        console.info('Callback when the checkbox is clicked')
      }
    }),
  })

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
    this.locationLoading = true;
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
        this.currentLocation.lng = location.longitude;
        this.currentLocation.lat = location.latitude;
        // console.log('更新经纬度',this.currentLocation.lng, this.currentLocation.lng )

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
      this.locationLoading = false;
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
      // console.log('更新经纬度1', addresses[0].subLocality)

      if (addresses && addresses.length > 0) {
        const address = addresses[0];
        // 优先使用详细地址，如果没有则使用行政区信息
        if (address.placeName) {
          this.currentLocation.address = address.placeName;
        } else if (address.locality && address.subLocality) {
          this.currentLocation.address = `${address.locality} ${address.subLocality}`;
        } else if (address.locality) {
          this.currentLocation.address = address.locality;
        } else {
          this.currentLocation.address = '未知位置';
        }
      } else {
        this.currentLocation.address = '未知位置';
      }
    } catch (error) {
      console.error('获取位置名称失败:', error);
      this.currentLocation.address = '未知位置';
    }

    // console.log('更新经纬度', this.currentLocation.address)
  }

  // 加载草稿功能
  loadDraft(): void {
    try {
      // 检查是否有草稿数据
      if (this.hasValidDraftData()) {
        // 显示草稿恢复确认对话框
        this.restoreDraftData();
      } else {
        console.log('没有检测到草稿数据');
      }
    } catch (error) {
      console.error('加载草稿失败:', error);
    } finally {
      this.isLoadDraft = false
    }
  }

  // 恢复草稿数据
  restoreDraftData(): void {
    try {
      this.goodsName = draftData.goodsName;
      this.goodsPrice = draftData.goodsPrice;
      this.exchangeWant = draftData.exchangeWant;
      this.goodsDescription = draftData.goodsDescription;
      this.selectedCategory = draftData.selectedCategory;
      this.goodsNewLevel = draftData.goodsNewLevel;
      this.goodsType = draftData.goodsType;
      this.selectedImages = draftData.selectedImages.slice(); // 创建新数组
      this.currentLocation = {
        lng: draftData.currentLocation.lng,
        lat: draftData.currentLocation.lat,
        address: draftData.currentLocation.address
      }; // 手动复制对象
      this.currentStep = draftData.currentStep;

      // console.log('草稿数据恢复成功');
      if (this.tokenStorage.currentTabIndex === 2) {
        prompt.showToast({
          message: '已恢复上次草稿',
          duration: 2000
        });
      }
    } catch (error) {
      console.error('恢复草稿数据失败:', error);
    }
  }

  // 保存草稿功能
  saveDraft(): void {
    try {
      this.updateDraftData();
      draftData.saveTime = new Date().getTime();

      console.log('草稿保存成功，时间:', new Date(draftData.saveTime).toLocaleString());
      prompt.showToast({
        message: '草稿已保存',
        duration: 1500 
      });

      this.hasDraftData = true;
    } catch (error) {
      console.error('保存草稿失败:', error);
      prompt.showToast({ 
        message: '保存草稿失败',
        duration: 2000 
      });
    }
  }

  // 自动保存草稿（页面离开时调用）
  autoSaveDraft(): void {
    try {
      // 检查是否有需要保存的数据
      if (this.hasFormData()) {
        this.updateDraftData();
        draftData.saveTime = new Date().getTime();
        
        console.log('自动保存草稿成功，时间:', new Date(draftData.saveTime).toLocaleString());
      } else {
        console.log('没有需要保存的表单数据，跳过自动保存');
      }
    } catch (error) {
      console.error('自动保存草稿失败:', error);
    }
  }

  // 检查是否有表单数据需要保存
  hasFormData(): boolean {
    return this.goodsName.trim() !== '' || 
           this.selectedCategory !== -1 || 
           this.selectedImages.length > 0 ||
           this.exchangeWant.trim() !== '' ||
           this.goodsPrice.trim() !== '';
  }

  // 更新草稿数据
  updateDraftData(): void {
    draftData.goodsName = this.goodsName;
    draftData.goodsPrice = this.goodsPrice;
    draftData.exchangeWant = this.exchangeWant;
    draftData.goodsDescription = this.goodsDescription;
    draftData.selectedCategory = this.selectedCategory;
    draftData.goodsNewLevel = this.goodsNewLevel;
    draftData.goodsType = this.goodsType;
    draftData.selectedImages = this.selectedImages.slice(); // 创建新数组避免引用问题
    draftData.currentLocation = {
      lng: this.currentLocation.lng,
      lat: this.currentLocation.lat,
      address: this.currentLocation.address
    }; // 手动复制对象
    draftData.currentStep = this.currentStep;
  }

  // 清除草稿数据
  clearDraft(): void {
    try {
      // 重置草稿数据
      draftData.goodsName = '';
      draftData.goodsPrice = '';
      draftData.exchangeWant = '';
      draftData.goodsDescription = '';
      draftData.selectedCategory = -1;
      draftData.goodsNewLevel = 3;
      draftData.goodsType = 3;
      draftData.selectedImages = [];
      draftData.currentLocation = { lng: 0, lat: 0, address: '' };
      draftData.currentStep = 1;
      draftData.saveTime = 0;

      this.hasDraftData = false;
      if (!this.isSubmitting) {
        prompt.showToast({
          message: '草稿已清除',
          duration: 1500
        });
      }
      this.reset()
    } catch (error) {
      console.error('清除草稿失败:', error);
    }
  }

  async loadCategories(){
    try {
      const res: CategorResult = await getCategory();
      if (res.code == 200) {
        this.categories = res.data || []
        this.exchangeCommonItems = this.categories.map(item => ({
          value: item.cate_name as ResourceStr
        }) as SelectOption);
      } else {
        console.log('获取分类失败!')
      }

    } catch (error) {
      prompt.showToast({
        message: (error as Error).message || '获取分类失败',
        duration: 2000
      });
      this.categories = [];
    }
  }

  // 多图片选择
  async selectImages(): Promise<void> {
    try {
      const photoSelectOptions: photoAccessHelper.PhotoSelectOptions = {
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 5 // 最多选择5张图片
      };

      const photoViewPicker = new photoAccessHelper.PhotoViewPicker();
      const result = await photoViewPicker.select(photoSelectOptions);

      if (result.photoUris && result.photoUris.length > 0) {
        const newImages: string[] = result.photoUris.map((uri: string, index: number) => (
          uri
        ));

        // 使用concat而不是spread操作符
        this.selectedImages = this.selectedImages.concat(newImages);
      }
    } catch (error) {
      console.error('选择图片失败:', error);
      prompt.showToast({ message: '图片选择失败' });
    }
  }

  selectSuggestion(suggestion: string): void {
    this.exchangeWant = suggestion;
    this.showExchangeSuggestions = false;
  }

  // 分步表单导航
  nextStep(): void {
    if (this.currentStep < 3) {
      this.currentStep++;
    }
  }

  prevStep(): void {
    if (this.currentStep > 1) {
      this.currentStep--;
    }
  }

  // 获取错误消息
  getErrorMessage(field: string): string {
    return this.formErrors.get(field) || '';
  }

  // 获取选择的分类名称
  getSelectedCategoryName(): string {
    const category = this.categories.find(cat => cat.cate_id === this.selectedCategory);
    return category ? category.cate_name : '未选择';
  }

  async submitGoods(): Promise<void> {
    this.isSubmitting = true;
    try {
      const goodsData: AddGoodsParams = {
        user_id: this.tokenStorage.userId,
        cate_id: this.selectedCategory,
        goods_name: this.goodsName.trim(),
        goods_desc: this.goodsDescription.trim(),
        goods_pic: this.selectedImages.join(','),
        goods_new_level: this.goodsNewLevel,
        goods_type: this.goodsType,
        goods_price: this.goodsType !== 1 ? parseFloat(this.goodsPrice) : 0,
        exchange_want: this.exchangeWant.trim(),
        goods_lng: this.currentLocation.lng,
        goods_lat: this.currentLocation.lat
      };

      const success = await addGoods(goodsData);
      if (success) {
        prompt.showToast({ message: '添加成功，等待管理员审核' });

        this.tokenStorage.isMineDataChange = true
        // 提交成功后清除草稿
        this.clearDraft();
      }else {
        prompt.showToast({ message: '发布失败' });
      }
    } catch (error) {
      console.error('提交失败:', error);
      prompt.showToast({ message: '提交失败，请重试' });
    } finally {
      this.isSubmitting = false;
    }
  }

  // 重置页面数据
  reset() {
    this.currentStep = 1
    this.selectedCategory = -1
    this.goodsName = ''
    this.goodsDescription = ''
    this.selectedImages = []
    this.goodsNewLevel = 3
    this.goodsType = 3
    this.goodsPrice = ''
    this.exchangeWant = ''
    this.currentLocation = {
      lng: 0,
      lat: 0,
      address: ''
    }
  }

  // 构建头部和步骤指示器
  @Builder
  buildHeader() {
    Column() {
      // 顶部导航
      Row({ space: 8 }) {
        Text('添加闲置物品')
          .fontSize(20)
          .fontColor('#1A1A1A')
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)

        // 草稿保存按钮
        Button('保存草稿')
          .fontSize(14)
          .fontColor('#007AFF')
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.saveDraft();
          })
          
        // 清除草稿按钮（当有草稿数据时显示）
        if (this.hasDraftData) {
          Button('清除草稿')
            .fontSize(14)
            .fontColor('#FF4D4F')
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              this.clearDraft();
            })
            .margin({ left: 8 })
        }
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)

      // 步骤指示器
      Row({ space: 8 }) {
        ForEach([1, 2, 3], (step: number) => {
          Column({ space: 4 }) {
            // 步骤圆点
            Stack() {
              Circle({ width: 24, height: 24 })
                .fill(this.currentStep >= step ? '#007AFF' : '#E8E8E8')

              if (this.currentStep > step) {
                Image($r('app.media.complete'))
                  .width(12)
                  .height(12)
              } else {
                Text(step.toString())
                  .fontSize(12)
                  .fontColor(this.currentStep >= step ? Color.White : '#999999')
              }
            }

            // 步骤标签
            Text(['基本信息', '详细信息', '确认提交'][step - 1])
              .fontSize(12)
              .fontColor(this.currentStep >= step ? '#007AFF' : '#999999')
          }
          .alignItems(HorizontalAlign.Center)
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
      .padding({ bottom: 16 })
    }
  }

  // 构建步骤1：基本信息
  @Builder
  buildStep1() {
    Column({ space: 24 }) {
      // 商品图片上传
      this.buildImageUpload()

      // 商品名称
      this.buildGoodsNameInput()

      // 分类选择（支持搜索和懒加载）
      this.buildCategorySelector()
    }
  }

  // 构建图片上传区域（支持拖拽排序）
  @Builder
  buildImageUpload() {
    Column({ space: 12 }) {
      Text('商品图片')
        .fontSize(18)
        .fontColor('#1A1A1A')
        .fontWeight(FontWeight.Medium)
        .alignSelf(ItemAlign.Start)

      // 图片网格布局
      Grid() {
        ForEach(this.selectedImages, (image: string, index: number) => {
          GridItem() {
            Stack() {
              // 图片显示
              Image(image)
                .width(80)
                .height(80)
                .borderRadius(8)
                .objectFit(ImageFit.Cover)
                .shadow({ radius: 4, color: '#1A000000', offsetX: 1, offsetY: 1 })

              // 删除按钮
              Button() {
                Image($r('app.media.delete'))
                  .width(12)
                  .height(12)
              }
              .width(20)
              .height(20)
              .backgroundColor('#FF4D4F')
              .borderRadius(10)
              .position({ x: 60, y: -4 })
              .onClick(() => {
                this.selectedImages.splice(index, 1);
              })
            }
          }
        }, (image: string) => image.toString())

        // 添加图片按钮
        if (this.selectedImages.length < 5) {
          GridItem() {
            Column({ space: 8 }) {
              Image($r('app.media.ic_add_photo'))
                .width('100%')

              Text('添加图片')
                .fontSize(12)
                .fontColor('#666666')
            }
            .width(80)
            .height(80)
            .backgroundColor('#F8F9FA')
            .border({ width: 2, color: '#E8E8E8', style: BorderStyle.Dashed })
            .borderRadius(12)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .onClick(() => {
              this.selectImages();
            })
          }
        }
      }
      .columnsTemplate('1fr 1fr 1fr 1fr')
      .width('100%')
      .columnsGap(12)
      .rowsGap(12)

      Row({space: 5}) {
        Text('图片URL：')
          .fontSize(14)
          .fontColor('#666666')
        TextInput({
          placeholder: '图片地址',
          text: $$this.avatarFile
        })
          .placeholderColor('#999999')
          .fontSize(16)
          .height(40)
          .layoutWeight(1)
          .backgroundColor('#F8F8F8')
          .borderRadius(8)
          .padding({ left: 12, right: 12 })
          .onChange((value: string) => {
            this.avatarFile = value;
            setTimeout(() => this.selectedImages = this.selectedImages.concat(value), 2000)
          })
      }
      .width('100%')
      Text('最多5张图片')
        .fontSize(12)
        .fontColor('#999999')
        .alignSelf(ItemAlign.Start)
    }
  }

  // 构建商品名称输入
  @Builder
  buildGoodsNameInput() {
    Column({ space: 8 }) {
      Row() {
        Text('商品名称')
          .fontSize(16)
          .fontColor('#1A1A1A')
          .fontWeight(FontWeight.Medium)
          .alignSelf(ItemAlign.Start)
        Text(' *')
          .fontSize(16)
          .fontColor('#FF4D4F')
      }

      TextInput({ placeholder: '请输入商品名称，不超过50字', text: this.goodsName })
        .width('100%')
        .height(48)
        .fontSize(16)
        .borderRadius(8)
        .backgroundColor('#F8F9FA')
        .padding({ left: 12, right: 12 })
        .onChange((value: string) => {
          this.goodsName = value;
        })

      if (this.getErrorMessage('goodsName')) {
        Text(this.getErrorMessage('goodsName'))
          .fontSize(12)
          .fontColor('#FF4D4F')
          .alignSelf(ItemAlign.Start)
      }
    }
  }

  // 构建分类选择器（支持搜索和懒加载）
  @Builder
  buildCategorySelector() {
    Column({ space: 8 }) {
      Row() {
        Text('商品分类')
          .fontSize(16)
          .fontColor('#1A1A1A')
          .fontWeight(FontWeight.Medium)
          .alignSelf(ItemAlign.Start)
        Text(' *')
          .fontSize(16)
          .fontColor('#FF4D4F')
      }


      Select(this.exchangeCommonItems)
        .width('100%')
        .value(this.selectedCategory > 0? this.exchangeCommonItems[this.categories.findIndex(item => item.cate_id === this.selectedCategory)].value : '请选择商品类型')
        .font({ size: 16, weight: 500 })
        .fontColor('#182431')
        .selectedOptionFont({ size: 16 })
        .optionFont({ size: 16, weight: 400 })
        .arrowPosition(ArrowPosition.END)
        .menuAlign(MenuAlignType.START, { dx: 0, dy: 0 })
        .onSelect((index: number) => {
          this.selectedCategory = this.categories[index].cate_id;
        })
        .avoidance(AvoidanceMode.COVER_TARGET);

      if (this.getErrorMessage('category')) {
        Text(this.getErrorMessage('category'))
          .fontSize(12)
          .fontColor('#FF4D4F')
          .alignSelf(ItemAlign.Start)
      }
    }
  }

  // 构建步骤2：详细信息
  @Builder
  buildStep2() {
    Column({ space: 24 }) {
      // 商品类型选择
      this.buildGoodsTypeSelector()

      // 新旧程度选择
      this.buildConditionSelector()

      // 价格输入
      if (this.goodsType > 1) {
        this.buildPriceInput()
      }

      // 期望交换输入
      if (this.goodsType !== 2) {
        this.buildExchangeInput()
      }

      // 商品描述
      this.buildDescriptionInput()
    }
  }

  // 构建价格输入
  @Builder
  buildPriceInput() {
    Column({ space: 8 }) {
      Row() {
        Text('商品价格')
          .fontSize(16)
          .fontColor('#1A1A1A')
          .fontWeight(FontWeight.Medium)
          .alignSelf(ItemAlign.Start)
        Text(' *')
          .fontSize(16)
          .fontColor('#FF4D4F')
      }

      TextInput({ placeholder: '请输入价格，单位：元', text: this.goodsPrice })
        .width('100%')
        .height(48)
        .fontSize(16)
        .borderRadius(8)
        .backgroundColor('#F8F9FA')
        .padding({ left: 12, right: 12 })
        .type(InputType.Number)
        .onChange((value: string) => {
          this.goodsPrice = value;
        })

      if (this.getErrorMessage('goodsPrice')) {
        Text(this.getErrorMessage('goodsPrice'))
          .fontSize(12)
          .fontColor('#FF4D4F')
          .alignSelf(ItemAlign.Start)
      }
    }
  }

  // 构建期望交换输入
  @Builder
  buildExchangeInput() {
    Column({ space: 8 }) {
      Row(){
        Text('期望交换')
          .fontSize(16)
          .fontColor('#1A1A1A')
          .fontWeight(FontWeight.Medium)
          .alignSelf(ItemAlign.Start)
        Text(' *')
          .fontSize(16)
          .fontColor('#FF4D4F')
      }

      TextInput({ placeholder: '请输入期望交换的物品', text: this.exchangeWant })
        .width('100%')
        .height(48)
        .fontSize(16)
        .borderRadius(8)
        .backgroundColor('#F8F9FA')
        .padding({ left: 12, right: 12 })
        .onChange((value: string) => {
          this.exchangeWant = value
        })

      if (this.getErrorMessage('exchangeWant')) {
        Text(this.getErrorMessage('exchangeWant'))
          .fontSize(12)
          .fontColor('#FF4D4F')
          .alignSelf(ItemAlign.Start)
      }
    }
  }

  // 构建新旧程度选择器
  @Builder
  buildConditionSelector() {
    Column({ space: 8 }) {
      Text('新旧程度')
        .fontSize(16)
        .fontColor('#1A1A1A')
        .fontWeight(FontWeight.Medium)
        .alignSelf(ItemAlign.Start)

      Row({ space: 8 }) {
        Scroll(){
          Row({ space: 5}){
            ForEach(this.conditionItems, (item: ConditionItem) => {
              Button(item.label)
                .fontSize(14)
                .fontColor(this.goodsNewLevel === item.level ? Color.White : '#666666')
                .backgroundColor(this.goodsNewLevel === item.level ? item.color : '#F8F9FA')
                .border({ width: 1, color: this.goodsNewLevel === item.level ? item.color : '#E8E8E8' })
                .borderRadius(20)
                .padding({ left: 16, right: 16 })
                .onClick(() => {
                  this.goodsNewLevel = item.level;
                })
            })
          }.padding({ left: 16, right: 16 })
        }
        .width('100%')
        .scrollBar(BarState.Off)
        .scrollable(ScrollDirection.Horizontal)
        .height(48)
      }
      .width('100%')
    }
  }

  // 构建商品类型选择器
  @Builder
  buildGoodsTypeSelector() {
    Column({ space: 12 }) {
      Text('交易类型')
        .fontSize(16)
        .fontColor('#1A1A1A')
        .fontWeight(FontWeight.Medium)
        .alignSelf(ItemAlign.Start)

      Grid() {
        ForEach(this.goodsTypeItems, (item: GoodsTypeItem) => {
          GridItem() {
            Column({ space: 8 }) {
              Stack() {
                Image($r(item.icon))
                  .width(24)
                  .height(24)
                  .fillColor(item.type === this.goodsType? '#007AFF' : '#666666')

                // if (this.goodsType === item.type) {
                //   Circle({ width: 12, height: 12 })
                //     .fill('#007AFF')
                //     .position({ x: 20, y: -4 })
                // }
              }

              Text(item.label)
                .fontSize(14)
                .fontColor(this.goodsType === item.type ? '#007AFF' : '#666666')
                .fontWeight(this.goodsType === item.type ? FontWeight.Bold : FontWeight.Normal)

              Text(item.description)
                .fontSize(12)
                .fontColor('#999999')
                .maxLines(2)
            }
            .width('100%')
            .height(120)
            .backgroundColor(this.goodsType === item.type ? '#E6F7FF' : '#F8F9FA')
            .border({ width: 2, color: this.goodsType === item.type ? '#007AFF' : '#E8E8E8' })
            .borderRadius(12)
            .padding(12)
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .onClick(() => {
              this.goodsType = item.type;
            })
          }
        })
      }
      .columnsTemplate('1fr 1fr 1fr')
      .width('100%')
      .columnsGap(12)
      .rowsGap(12)
    }
  }

  // 构建步骤3：确认提交
  @Builder
  buildStep3() {
    Column({ space: 24 }) {
      // 确认信息
      this.buildConfirmation()

      // 位置信息
      this.buildLocationInfo()
    }
  }

  // 构建确认信息
  @Builder
  buildConfirmation() {
    Column({ space: 20 }) {
      Text('商品信息预览')
        .fontSize(18)
        .fontColor('#1A1A1A')
        .fontWeight(FontWeight.Bold)
        .alignSelf(ItemAlign.Start)

      // 图片预览
      if (this.selectedImages.length > 0) {
        Scroll() {
          Row({ space: 12 }) {
            ForEach(this.selectedImages, (image: string) => {
              Image(image)
                .width(80)
                .height(80)
                .borderRadius(8)
                .objectFit(ImageFit.Cover)
            })
          }
        }
        .scrollBar(BarState.Off)
      }

      // 基本信息
      Column({ space: 16 }) {
        Row() {
          Text('商品名称：')
            .fontSize(14)
            .fontColor('#666666')
          Text(this.goodsName || '未填写')
            .fontSize(14)
            .fontColor('#FF4D4F')
            .fontWeight(FontWeight.Medium)
        }

        Row() {
          Text('商品分类：')
            .fontSize(14)
            .fontColor('#666666')
          Text(this.getSelectedCategoryName())
            .fontSize(14)
            .fontColor('#FF4D4F')
            .fontWeight(FontWeight.Medium)
        }

        Row() {
          Text('新旧程度：')
            .fontSize(14)
            .fontColor('#666666')
          Text(this.conditionItems.find(item => item.level === this.goodsNewLevel)?.label || '未选择')
            .fontSize(14)
            .fontColor('#FF4D4F')
            .fontWeight(FontWeight.Medium)
        }

        Row() {
          Text('交易类型：')
            .fontSize(14)
            .fontColor('#666666')
          Text(this.goodsTypeItems.find(item => item.type === this.goodsType)?.label || '未选择')
            .fontSize(14)
            .fontColor('#FF4D4F')
            .fontWeight(FontWeight.Medium)
        }

        if (this.goodsType !== 1) {
          Row() {
            Text('商品价格：')
              .fontSize(14)
              .fontColor('#666666')
            Text(`${this.goodsPrice || '0'} 元`)
              .fontSize(14)
              .fontColor('#FF4D4F')
              .fontWeight(FontWeight.Medium)
          }
        }

        if (this.goodsType !== 2) {
          Row() {
            Text('期望交换：')
              .fontSize(14)
              .fontColor('#666666')
            Text(this.exchangeWant || '未填写')
              .fontSize(14)
              .fontColor('#FF4D4F')
              .fontWeight(FontWeight.Medium)
          }
        }

        if (this.goodsDescription) {
          Row() {
            Text('商品描述：')
              .fontSize(14)
              .fontColor('#666666')
              .alignSelf(ItemAlign.Start)
            Text(this.goodsDescription)
              .fontSize(14)
              .fontColor('#FF4D4F')
              .alignSelf(ItemAlign.Start)
          }
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  // 构建信息项
  @Builder
  buildInfoItem(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor('#666666')
        .width(80)

      Text(value || '未填写')
        .fontSize(14)
        .fontColor('#ffff0000')
        .layoutWeight(1)
    }
    .width('100%')
    .height(36)
    .alignItems(VerticalAlign.Center)
  }

  // 构建位置信息
  @Builder
  buildLocationInfo() {
    Column({ space: 8 }) {
      Row() {
        Text('位置信息')
          .fontSize(16)
          .fontColor('#1A1A1A')
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)

        Button('重新获取位置')
          .fontSize(12)
          .fontColor('#007AFF')
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.getCurrentLocation();
          })
      }

      Row() {
        Image($r('app.media.ic_location'))
          .width(16)
          .height(16)
        if (this.locationLoading) {
          LoadingProgress()
            .color(Color.Gray)
            .layoutWeight(1)
        } else {
          Text(this.currentLocation.address)
            .fontSize(14)
            .fontColor('#666666')
            .layoutWeight(1)
            .margin({ left: 8 })
        }
      }
      .width('100%')
      .height(36)
      .alignItems(VerticalAlign.Center)
    }
  }

  // 构建商品描述输入
  @Builder
  buildDescriptionInput() {
    Column({ space: 8 }) {
      Text('商品描述')
        .fontSize(16)
        .fontColor('#1A1A1A')
        .fontWeight(FontWeight.Medium)
        .alignSelf(ItemAlign.Start)

      TextArea({ placeholder: '请输入商品详细描述（可选）', text: this.goodsDescription })
        .width('100%')
        .height(120)
        .fontSize(16)
        .borderRadius(8)
        .backgroundColor('#F8F9FA')
        .padding(12)
        .onChange((value: string) => {
          this.goodsDescription = value;
        })
    }
  }

  // 构建导航按钮
  @Builder
  buildNavigation() {
    Row({ space: 12 }) {
      if (this.currentStep > 1) {
        Button('上一步')
          .layoutWeight(1)
          .height(48)
          .fontSize(16)
          .fontColor('#007AFF')
          .backgroundColor(Color.Transparent)
          .border({ width: 1, color: '#007AFF' })
          .borderRadius(24)
          .onClick(() => {
            this.prevStep();
          })
      }

      Button(this.currentStep === 3 ? '提交' : '下一步')
        .layoutWeight(1)
        .height(48)
        .fontSize(16)
        .fontColor(Color.White)
        .backgroundColor('#007AFF')
        .borderRadius(24)
        .onClick(() => {
          if (this.currentStep === 1) {
            if (this.goodsName.trim() === '' || this.selectedCategory < 0) {
              this.dialogControllerImage.open()
            } else {
              this.nextStep();
            }
          } else if (this.currentStep === 2) {
            if ((this.goodsType === 1 && this.exchangeWant.trim() === '') || (this.goodsType === 2 && this.goodsPrice.trim() === '') || (this.goodsType === 3 && (this.exchangeWant.trim() === '' || this.goodsPrice.trim() === ''))) {
              this.dialogControllerImage.open()
            } else {
              this.nextStep();
            }
          } else {
            this.submitGoods();
          }
        })
    }
    .width('100%')
    .padding({ top: 24, bottom: 24 })
  }

  build() {
    Stack() {
      Column() {
        // 顶部导航和步骤指示器
        this.buildHeader()

        // 分步表单内容
        Column() {
          Scroll() {
            List(){
              if (this.currentStep === 1) {
                this.buildStep1()
              } else if (this.currentStep === 2) {
                this.buildStep2()
              } else if (this.currentStep === 3) {
                this.buildStep3()
              }
              ListItem() {
                // 导航按钮
                this.buildNavigation()
              }
            }
          }
          .scrollBar(BarState.Off)
          .scrollable(ScrollDirection.Vertical)
          .padding({ left: 16, right: 16 })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Color.White)

      if (this.isSubmitting || this.isLoadDraft) {
        Column() {
          LoadingProgress()
            .color('#ff1987ff')
            .width(40)
            .height(40)
          Text(this.isSubmitting? '上传中...' : '草稿加载中...')
            .fontSize(14)
            .fontColor('#ff000000')
            .margin({ top: 12 })
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#bfffffff')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }
}