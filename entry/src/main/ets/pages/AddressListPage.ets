import { AddressInfo, AddressListResult } from '../models/global';
import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { getAddressList, deleteAddress, setDefaultAddress } from '../services/ApiService';
import { TokenStorage } from '../stores/User';

// 操作结果接口
interface OperationResult {
  code: number;
  message: string;
  data?: string;
}

@Entry
@ComponentV2
export struct AddressListPage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local addressList: AddressInfo[] = [];
  @Local isLoading: boolean = false;
  @Local showDeleteDialog: boolean = false;
  @Local deletingAddrId: number = 0;

  async aboutToAppear(): Promise<void> {
    if (this.tokenStorage.token) {
      await this.loadAddressList();
    }
  }

  // 监听 token 变化
  @Monitor('tokenStorage.token')
  async onTokenChange(): Promise<void> {
    if (this.tokenStorage.token) {
      await this.loadAddressList();
    } else {
      this.addressList = []
    }
  }

  // 监听 变化
  @Monitor('tokenStorage.isAddressDataChange')
  async onAddressChange(): Promise<void> {
    if (this.tokenStorage.isAddressDataChange) {
      await this.loadAddressList();
      this.tokenStorage.isAddressDataChange = false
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

  // 删除地址
  async handleDeleteAddress(): Promise<void> {
    try {
      const res: OperationResult = await deleteAddress(this.deletingAddrId, this.tokenStorage.userId);
      if (res.code === 200) {
        prompt.showToast({
          message: '删除成功',
          duration: 2000
        });
        await this.loadAddressList();
        if (this.addressList.length > 0) {
          await this.handleSetDefaultAddress(this.addressList[0].addr_id)
        }
      } else {
        prompt.showToast({
          message: res.message || '删除失败',
          duration: 2000
        });
      }
    } catch (error) {
      prompt.showToast({
        message: (error as Error).message || '网络错误，请重试',
        duration: 2000
      });
    } finally {
      this.showDeleteDialog = false;
      this.deletingAddrId = 0;
    }
  }

  // 设置默认地址
  async handleSetDefaultAddress(addrId: number): Promise<void> {
    try {
      const res: OperationResult = await setDefaultAddress(addrId, this.tokenStorage.userId);
      if (res.code === 200) {
        prompt.showToast({
          message: '设置默认地址成功',
          duration: 2000
        });
        // 重新加载地址列表
        await this.loadAddressList();
      } else {
        prompt.showToast({
          message: res.message || '设置失败',
          duration: 2000
        });
      }
    } catch (error) {
      prompt.showToast({
        message: (error as Error).message || '网络错误，请重试',
        duration: 2000
      });
    }
  }

  // 跳转到添加地址页面
  goToAddAddress(): void {
    router.pushUrl({
      url: 'pages/AddressEditPage',
      params: { mode: 0 }
    });
  }

  // 跳转到编辑地址页面
  goToEditAddress(address: AddressInfo): void {
    router.pushUrl({
      url: 'pages/AddressEditPage',
      params: { 
        mode: 1,
        address: address
      }
    });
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
      
      Text('地址管理')
        .fontSize(18)
        .fontColor('#333333')
        .fontWeight(FontWeight.Bold)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)
      
      // 添加地址按钮
      Image($r('app.media.add'))
        .width(24)
        .height(24)
        .onClick(() => {
          this.goToAddAddress();
        })
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .backgroundColor(Color.White)
    .border({ width: { bottom: 1 }, color: '#E5E5E5', style: BorderStyle.Solid })
  }

  @Builder
  buildAddressItem(address: AddressInfo) {
    Row({ space: 12 }) {
      // 左侧选择区域 - 使用圆形表示
      Column() {
        Radio({ value: address.addr_id.toString(), group: 'radioGroup' })
          .checked(address.is_default === 1)
            .onClick(() => {
              if (address.is_default === 0) {
                this.handleSetDefaultAddress(address.addr_id);
              }
            })
      }
      .justifyContent(FlexAlign.Center)
      .width(24)
      .height(24)

      // 地址信息
      Column({ space: 8 }) {
        Row() {
          Text(address.addr_name)
            .fontSize(16)
            .fontColor('#333333')
            .fontWeight(FontWeight.Medium)
          
          Text(address.addr_phone)
            .fontSize(14)
            .fontColor('#666666')
            .margin({ left: 12 })
          
          if (address.is_default === 1) {
            Text('默认')
              .fontSize(12)
              .fontColor('#007AFF')
              .backgroundColor('#007AFF10')
              .borderRadius(4)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .margin({ left: 8 })
          }
          
          Blank()
        }
        .width('100%')

        Text(address.addr_detail)
          .fontSize(14)
          .fontColor('#666666')
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      // 操作按钮 - 使用文本按钮
      Column({ space: 12 }) {
        Image($r('app.media.ic_edit'))
          .width(16)
          .onClick(() => {
            this.goToEditAddress(address);
          })
        Image($r('app.media.ic_delete'))
          .width(16)
          .fillColor('#ffff1a1a')
          .onClick(() => {
            this.deletingAddrId = address.addr_id;
            // this.handleDeleteAddress();
            this.getUIContext().showAlertDialog(
              {
                title: '警告',
                message: '是否确认删除',
                autoCancel: true,
                alignment: DialogAlignment.Center,
                offset: { dx: 0, dy: -20 },
                gridCount: 3,
                width: 300,
                height: 200,
                cornerRadius: 20,
                textStyle: { wordBreak: WordBreak.BREAK_ALL },
                primaryButton: {
                  value: '取消',
                  action: () => {
                    console.info('Callback when the first button is clicked');
                  }
                },
                secondaryButton: {
                  enabled: true,
                  defaultFocus: true,
                  style: DialogButtonStyle.HIGHLIGHT,
                  value: '确认',
                  action: () => {
                    this.handleDeleteAddress();
                  }
                },
                cancel: () => {
                  console.info('Closed callbacks');
                },
                onWillDismiss: (dismissDialogAction: DismissDialogAction) => {
                  console.info(`reason= ${dismissDialogAction.reason}`);
                  console.info('AlertDialog onWillDismiss');
                  if (dismissDialogAction.reason === DismissReason.PRESS_BACK) {
                    dismissDialogAction.dismiss();
                  }
                  if (dismissDialogAction.reason === DismissReason.TOUCH_OUTSIDE) {
                    dismissDialogAction.dismiss();
                  }
                }
              }
            )
          })
      }
      // .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .padding({ top: 16, bottom: 16, left: 16, right: 16 })
    .backgroundColor(Color.White)
    .borderRadius(8)
    .margin({ bottom: 8 })
  }

  @Builder
  buildEmptyState() {
    Column() {
      // 使用文字图标代替图片
      Image($r('app.media.null'))
        .width(150)

      Text('暂无收货地址')
        .fontSize(16)
        .fontColor('#999999')
        .margin({ top: 16 })
    }
    .width('100%')
    .height('100%')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  buildDeleteDialog() {
    if (this.showDeleteDialog) {
      Column() {
        // 遮罩层
        Blank()
          .backgroundColor('#00000060')
          .onClick(() => {
            this.showDeleteDialog = false;
          })

        // 对话框
        Column({ space: 20 }) {
          Text('确认删除')
            .fontSize(18)
            .fontColor('#333333')
            .fontWeight(FontWeight.Bold)
            .textAlign(TextAlign.Center)

          Text('确定要删除这个地址吗？删除后无法恢复')
            .fontSize(14)
            .fontColor('#666666')
            .textAlign(TextAlign.Center)

          Row({ space: 12 }) {
            Button('取消')
              .fontSize(16)
              .fontColor('#666666')
              .backgroundColor('#F5F5F5')
              .borderRadius(8)
              .layoutWeight(1)
              .height(44)
              .onClick(() => {
                this.showDeleteDialog = false;
              })

            Button('删除')
              .fontSize(16)
              .fontColor(Color.White)
              .backgroundColor('#FF3B30')
              .borderRadius(8)
              .layoutWeight(1)
              .height(44)
              .onClick(() => {
                console.log('点击')
                // this.handleDeleteAddress();
                this.getUIContext().showAlertDialog(
                  {
                    title: '警告',
                    message: '是否确认删除',
                    autoCancel: true,
                    alignment: DialogAlignment.Center,
                    offset: { dx: 0, dy: -20 },
                    gridCount: 3,
                    width: 300,
                    height: 200,
                    cornerRadius: 20,
                    borderWidth: 1,
                    borderStyle: BorderStyle.Dashed, // 使用borderStyle属性，需要和borderWidth属性一起使用
                    borderColor: Color.Blue, // 使用borderColor属性，需要和borderWidth属性一起使用
                    backgroundColor: Color.White,
                    shadow: ({
                      radius: 20,
                      color: Color.Grey,
                      offsetX: 50,
                      offsetY: 0
                    }),
                    textStyle: { wordBreak: WordBreak.BREAK_ALL },
                    confirm: {
                      value: 'button',
                      action: () => {
                        // this.handleDeleteAddress();
                      }
                    },
                    cancel: () => {
                      console.info('Closed callbacks');
                    },
                    onWillDismiss: (dismissDialogAction: DismissDialogAction) => {
                      console.info(`reason= ${dismissDialogAction.reason}`);
                      console.info('AlertDialog onWillDismiss');
                      if (dismissDialogAction.reason === DismissReason.PRESS_BACK) {
                        dismissDialogAction.dismiss();
                      }
                      if (dismissDialogAction.reason === DismissReason.TOUCH_OUTSIDE) {
                        dismissDialogAction.dismiss();
                      }
                    }
                  }
                )
              })
          }
          .width('100%')
        }
        .width('80%')
        .backgroundColor(Color.White)
        .borderRadius(12)
        .padding(20)
        .alignSelf(ItemAlign.Center)
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
    }
  }

  @Builder
  buildAddButton() {
    Button('添加新地址')
      .fontSize(16)
      .fontColor(Color.White)
      .backgroundColor('#007AFF')
      .borderRadius(8)
      .width('90%')
      .height(48)
      .margin({ bottom: 20 })
      .onClick(() => {
        this.goToAddAddress();
      })
  }

  build() {
    Column() {
      // 头部
      this.buildHeader()

      // 地址列表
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
        .layoutWeight(1)
      } else if (this.addressList.length === 0) {
        Column() {
          this.buildEmptyState()
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        Column() {
          Scroll() {
            Column() {
              ForEach(this.addressList, (address: AddressInfo) => {
                this.buildAddressItem(address)
              })
            }
            .padding({ left: 16, right: 16, top: 16 })
          }
          .scrollBar(BarState.Off)
          // .layoutWeight(1)

          // this.buildAddButton()
        }
        .width('100%')
        .height('100%')
      }
      //
      // // 删除确认对话框
      // this.buildDeleteDialog()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}