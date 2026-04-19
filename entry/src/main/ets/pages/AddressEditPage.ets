import { AddressInfo, AddressListResult, AddressParams } from '../models/global';
import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { addAddress, editAddress, getAddressList } from '../services/ApiService';
import { TokenStorage } from '../stores/User';

interface AddressId {
  addr_id: number
}
// 操作结果接口
interface OperationResult {
  code: number;
  message: string;
  data?: AddressId;
}

interface Params {
  mode: number;
  address?: AddressInfo;
}
@Entry
@ComponentV2
export struct AddressEditPage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local mode: number = 0; // 模式：add-添加，edit-编辑
  @Local address: AddressInfo = {
    addr_id: 0,
    user_id: 0,
    addr_name: '',
    addr_phone: '',
    addr_detail: '',
    is_default: 0,
    create_time: ''
  };
  
  @Local addrName: string = '';
  @Local addrPhone: string = '';
  @Local addrDetail: string = '';
  @Local isDefault: boolean = false;
  @Local isLoading: boolean = false;
  @Local addressList: AddressInfo[] = [];

  async aboutToAppear(): Promise<void> {
    await this.loadAddressList()
    // 从路由参数获取模式和数据
    const params: Params = router.getParams() as Params;
    if (params && typeof params === 'object') {
      this.mode = params.mode as number || 0;

      if (this.mode === 1 && params.address) {
        try {
          const addressData = params.address as AddressInfo;
          this.address = addressData;
          this.addrName = addressData.addr_name;
          this.addrPhone = addressData.addr_phone;
          this.addrDetail = addressData.addr_detail;
          this.isDefault = addressData.is_default === 1;
        } catch (error) {
          console.error('解析地址数据失败:', error);
        }
      }
    }
  }

  // 加载地址列表
  async loadAddressList(): Promise<void> {
    this.isLoading = true;
    try {
      const res: AddressListResult = await getAddressList(this.tokenStorage.userId);
      if (res.code === 200) {
        this.addressList = res.data || [];
      } else {
        console.log('获取地址列表失败')
      }
    } catch (error) {
      prompt.showToast({
        message: (error as Error).message || '网络错误，请重试',
        duration: 2000
      });
    } finally {
      this.isLoading = false;
    }
  }

  // 验证表单
  validateForm(): boolean {
    if (!this.addrName.trim()) {
      prompt.showToast({
        message: '请输入收货人姓名',
        duration: 2000
      });
      return false;
    }

    if (!this.addrPhone.trim()) {
      prompt.showToast({
        message: '请输入收货人电话',
        duration: 2000
      });
      return false;
    }

    // 简单的手机号验证
    const phoneRegex = /^1[3-9]\d{9}$/;
    if (!phoneRegex.test(this.addrPhone.trim())) {
      prompt.showToast({
        message: '请输入有效的手机号码',
        duration: 2000
      });
      return false;
    }

    if (!this.addrDetail.trim()) {
      prompt.showToast({
        message: '请输入详细地址',
        duration: 2000
      });
      return false;
    }

    return true;
  }

  // 保存地址
  async handleSave(): Promise<void> {
    if (!this.validateForm()) {
      return;
    }

    this.isLoading = true;
    try {
      let res: OperationResult;

      if (this.mode === 0) {
        const params: AddressParams = {
          user_id: this.tokenStorage.userId,
          addr_name: this.addrName.trim(),
          addr_phone: this.addrPhone.trim(),
          addr_detail: this.addrDetail.trim(),
          is_default: this.isDefault ? 1 : (this.addressList.length > 0? 0 : 1)
        };
        // 添加地址
        res = await addAddress(params);
      } else {
        // 编辑地址
        const editParams: AddressParams = {
          addr_id: this.address.addr_id,
          user_id: this.tokenStorage.userId,
          addr_name: this.addrName.trim(),
          addr_phone: this.addrPhone.trim(),
          addr_detail: this.addrDetail.trim(),
          is_default: this.isDefault ? 1 : 0
        };
        res = await editAddress(editParams);
      }

      if (res.code === 200) {
        prompt.showToast({
          message: this.mode === 0 ? '添加成功' : '修改成功',
          duration: 2000
        });
        this.tokenStorage.isAddressDataChange = true
        // 返回地址列表页面
        router.back();
      } else {
        prompt.showToast({
          message: res.message || (this.mode === 0 ? '添加失败' : '修改失败'),
          duration: 2000
        });
      }
    } catch (error) {
      prompt.showToast({
        message: (error as Error).message || '网络错误，请重试',
        duration: 2000
      });
    } finally {
      this.isLoading = false;
    }
  }

  @Builder
  buildHeader() {
    Row() {
      // 返回按钮
      Image($r('app.media.back'))
        .width(24)
        .height(24)
        .onClick(() => {
          router.back();
        })
      
      Text(this.mode === 0 ? '添加地址' : '编辑地址')
        .fontSize(18)
        .fontColor('#333333')
        .fontWeight(FontWeight.Bold)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)
      
      // 保存按钮
      Button('保存')
        .fontSize(16)
        .fontColor('#007AFF')
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          this.handleSave();
        })
    }
    .width('100%')
    .height(56)
    .padding({ left: 10 })
    .backgroundColor(Color.White)
    .border({ width: { bottom: 1 }, color: '#E5E5E5', style: BorderStyle.Solid })
  }

  @Builder
  buildFormItem(label: string, placeholder: string, value: string, onValueChange: (value: string) => void, inputType: InputType = InputType.Normal) {
    Column({ space: 8 }) {
      Text(label)
        .fontSize(14)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .textAlign(TextAlign.Start)

      TextInput({
        placeholder: placeholder,
        text: value
      })
        .width('100%')
        .height(44)
        .fontSize(16)
        .fontColor('#333333')
        .backgroundColor('#fff')
        .borderRadius(8)
        .padding({ left: 12, right: 12 })
        .onChange((newValue: string) => {
          onValueChange(newValue);
        })
        .type(inputType)
    }
    .width('100%')
    .padding({ top: 16, bottom: 16, left: 10, right: 10 })
    // .border({
    //   width: { bottom: 1 },
    //   color: '#ffe0e0e0',
    //   style: BorderStyle.Solid
    // })
  }

  @Builder
  buildDefaultAddressSwitch() {
    Row() {
      Text('设为默认地址')
        .fontSize(16)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
        .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: this.isDefault })
        .onChange((isOn: boolean) => {
          this.isDefault = isOn;
        })
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .backgroundColor(Color.White)
    .border({ 
      width: { bottom: 1 },
      color: '#F0F0F0',
      style: BorderStyle.Solid 
    })
  }

  @Builder
  buildSaveButton() {
    Button(this.mode === 0 ? '添加地址' : '保存修改')
      .fontSize(16)
      .fontColor(Color.White)
      .backgroundColor('#007AFF')
      .borderRadius(8)
      .width('90%')
      .height(48)
      .margin({ top: 24, bottom: 20 })
      .enabled(!this.isLoading)
      .onClick(() => {
        this.handleSave();
      })
  }

  @Builder
  buildLoadingOverlay() {
    if (this.isLoading) {
      Column() {
        // 遮罩层
        Blank()
          .backgroundColor('#00000040')
        
        // 加载指示器
        Column({ space: 12 }) {
          LoadingProgress()
            .width(40)
            .height(40)
            .color('#007AFF')
          
          Text('保存中...')
            .fontSize(14)
            .fontColor('#333333')
        }
        .backgroundColor(Color.White)
        .borderRadius(12)
        .padding(24)
        .alignSelf(ItemAlign.Center)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
    }
  }

  build() {
    Column() {
      // 头部
      this.buildHeader()

      Scroll() {
        Column({ space: 0 }) {
          // 收货人姓名
          this.buildFormItem(
            '收货人',
            '请输入收货人姓名',
            this.addrName,
            (value: string) => {
              this.addrName = value;
            }
          )

          // 联系电话
          this.buildFormItem(
            '联系电话',
            '请输入收货人手机号',
            this.addrPhone,
            (value: string) => {
              this.addrPhone = value;
            },
            InputType.Number
          )

          // 详细地址
          Column({ space: 8 }) {
            Text('详细地址')
              .fontSize(14)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .textAlign(TextAlign.Start)

            TextArea({
              placeholder: '请输入详细地址，如：XX省XX市XX区XX街道XX号',
              text: this.addrDetail
            })
              .width('100%')
              .height(100)
              .fontSize(16)
              .fontColor('#333333')
              .backgroundColor('#ffffffff')
              .borderRadius(8)
              .padding({ top: 12, bottom: 12 })
              .onChange((newValue: string) => {
                this.addrDetail = newValue;
              })
          }
          .width('100%')
          .padding({ top: 16, bottom: 16, left: 12, right: 12 })
          .border({ 
            width: { bottom: 1 },
            color: '#F0F0F0',
            style: BorderStyle.Solid 
          })

          // 默认地址开关
          this.buildDefaultAddressSwitch()

          // 提示信息
          Column({ space: 8 }) {
            Text('温馨提示')
              .fontSize(14)
              .fontColor('#FF6B00')
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .textAlign(TextAlign.Start)

            Text('1. 请确保收货信息准确无误')
              .fontSize(12)
              .fontColor('#666666')
              .width('100%')
              .textAlign(TextAlign.Start)

            Text('2. 默认地址将在下单时自动选中')
              .fontSize(12)
              .fontColor('#666666')
              .width('100%')
              .textAlign(TextAlign.Start)

            Text('3. 最多可保存10个收货地址')
              .fontSize(12)
              .fontColor('#666666')
              .width('100%')
              .textAlign(TextAlign.Start)
          }
          .width('100%')
          .padding({ top: 16, bottom: 16, left: 16, right: 16 })
          .backgroundColor('#FFF9F0')
          .borderRadius(8)
          .margin({ top: 16, left: 16, right: 16 })

          // 保存按钮
          Column() {
            this.buildSaveButton()
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
        }
      }
      .scrollBar(BarState.Off)
      .layoutWeight(1)

      // 加载遮罩层
      this.buildLoadingOverlay()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}