import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { applyTrade, getUserInfo, getAddressList } from '../services/ApiService';
import { GoodsInfo, TradeApplyParams, TradeParams, UserInfo, AddressInfo, AddressListResult } from '../models/global';
import { TokenStorage } from '../stores/User';

// 路由参数接口
interface RouterParams {
  goods: string; // JSON字符串
  tradeType: number; // 交易类型：1-购买，2-交换
}

interface User{
  code:number,
  message: string,
  data?: UserInfo
}

interface TradeId{
  Trade_id:number
}
interface TradeApply{
  code:number,
  message: string,
  data?: TradeId
}

@Entry
@ComponentV2
export struct SettlementPage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  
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
  @Local merchantInfo: UserInfo = {
    user_id: 0,
    user_account: '',
    user_pwd: '',
    user_nickname: '',
    user_avatar: '',
    introduction: '',
    user_lng: 0,
    user_lat: 0,
    user_status: '',
    create_time: '',
    update_time: ''
  }
  @Local tradeType: number = 1; // 1-购买，2-交换
  @Local exchangeType: number = 1; // 交换类型：1-当面交换，2-邮寄交换
  @Local selectedAddrId: number = 0; // 选中的地址ID
  @Local applyPrice: string = ''; // 报价/协商价格
  @Local applyItem: string = ''; // 交换物品
  @Local applyDesc: string = ''; // 申请备注
  @Local isSubmitting: boolean = false;
  @Local imageUrls: string[] = [];
  @Local addressList: AddressInfo[] = []; // 地址列表
  @Local showAddressPicker: boolean = false; // 是否显示地址选择器
  @Local selectedAddr: AddressInfo = this.addressList.find(addr => addr.addr_id === this.selectedAddrId) || {
    addr_id: 1,
    user_id: this.tokenStorage.userId,
    addr_name: '',
    addr_phone: '',
    addr_detail: '',
    is_default: 0,
    create_time: '',
  }

  async aboutToAppear(): Promise<void> {
    const params = router.getParams() as RouterParams;
    if (params) {
      try {
        this.goods = JSON.parse(params.goods);
        this.tradeType = params.tradeType;
        this.initializeImageUrls();
        const res: User = await getUserInfo(this.goods.user_id)
        if (res.code === 200) {
          this.merchantInfo = res.data!
        }
        // 如果是购买类型，默认价格为商品价格
        if (this.tradeType === 1) {
          const price = Number(this.goods.goods_price);
          this.applyPrice = price.toString();
        }
        // 获取用户地址列表
        await this.loadAddressList();
      } catch (error) {
        console.error('解析商品数据失败:', error);
        prompt.showToast({ message: '数据加载失败', duration: 2000 });
        router.back();
      }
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
    try {
      const res: AddressListResult = await getAddressList(this.tokenStorage.userId);
      if (res.code === 200 && res.data) {
        this.addressList = res.data;
        // 如果有默认地址，设置为选中
        const defaultAddr = this.addressList.find(addr => addr.is_default === 1);
        if (defaultAddr) {
          this.selectedAddrId = defaultAddr.addr_id;
          this.selectedAddr = this.addressList.find(addr => addr.addr_id === this.selectedAddrId)!
        }
      }
    } catch (error) {
      console.error('获取地址列表失败:', error);
    }
  }

  // 初始化图片URL列表
  initializeImageUrls() {
    this.imageUrls = [];
    if (this.goods.goods_pic) {
      const pics = this.goods.goods_pic.split(',').map(pic => pic.trim()).filter(pic => pic);
      if (pics.length > 0) {
        this.imageUrls = pics;
      } else {
        this.imageUrls = [this.goods.goods_pic];
      }
    }
  }

  // 提交交易申请
  async submitTrade(): Promise<void> {
    if (this.tradeType === 1 && (!this.applyPrice || parseFloat(this.applyPrice) <= 0)) {
      prompt.showToast({ message: '请输入购买价格', duration: 2000 });
      return;
    }

    if (this.tradeType === 2 && !this.applyItem.trim()) {
      prompt.showToast({ message: '请输入交换物品', duration: 2000 });
      return;
    }

    // 验证购买类型下的交换类型和地址选择
    if (this.tradeType === 1) {
      if (this.exchangeType === 2 && this.selectedAddrId === 0) {
        prompt.showToast({ message: '请选择邮寄地址', duration: 2000 });
        return;
      }
    }

    this.isSubmitting = true;

    try {
      const params: TradeApplyParams = {
        from_user_id: this.tokenStorage.userId,
        to_user_id: this.goods.user_id,
        goods_id: this.goods.goods_id,
        trade_type: this.tradeType,
        exchange_type: this.tradeType === 1 ? this.exchangeType : undefined,
        addr_id: this.tradeType === 1 && this.exchangeType === 2 ? this.selectedAddrId : undefined,
        apply_price: this.tradeType === 1 ? parseFloat(this.applyPrice) : undefined,
        apply_item: this.tradeType === 2 ? this.applyItem.trim() : undefined,
        apply_desc: this.applyDesc.trim() || undefined
      };

      const res: TradeApply = await applyTrade(params);

      if (res.code === 200) {
        prompt.showToast({
          message: this.tradeType === 1 ? '购买申请已提交' : '交换申请已提交',
          duration: 2000
        });
        // 返回上一页
        router.back();
      } else {
        prompt.showToast({
          message: res.message || '提交失败，请重试',
          duration: 2000
        });
      }
    } catch (error) {
      console.error('提交交易申请失败:', error);
      prompt.showToast({ message: '网络错误，请重试', duration: 2000 });
    } finally {
      setTimeout(() => {
        this.isSubmitting = false;
      }, 1000);
    }
  }

  // 顶部导航栏
  @Builder
  buildHeader() {
    Row({ space: 12 }) {
      // 返回按钮
      Button(){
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

      Text(this.tradeType === 1 ? '确认购买' : '确认交换')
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

  // 商品信息卡片
  @Builder
  buildGoodsInfoCard() {
    Column({ space: 16 }) {
      // 商品图片和名称
      Row({ space: 12 }) {
        // 商品图片
        Column() {
          Image(this.imageUrls[0] || $r('app.media.null'))
            .width(60)
            .height(60)
            .objectFit(ImageFit.Cover)
            .borderRadius(8)
        }
        .width(60)
        .height(60)

        // 商品信息
        Column({ space: 4 }) {
          Text(this.goods.goods_name || '商品名称')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#333333')
            .width('100%')
            .textAlign(TextAlign.Start)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          Row({ space: 8 }) {
            if (this.goods.goods_type === 1) {
              Text('交换')
                .fontSize(12)
                .fontColor('#666666')
            } else if (this.goods.goods_type === 2) {
              Text(`¥${this.goods.goods_price}`)
                .fontSize(14)
                .fontColor('#FF3B30')
                .fontWeight(FontWeight.Medium)
            } else {
              Row({ space: 4 }) {
                Text(this.tradeType === 1? '¥' + this.goods.goods_price : this.goods.exchange_want)
                  .fontSize(14)
                  .fontColor('#FF3B30')
                  .fontWeight(FontWeight.Medium)
                // Text(`可${this.goods.exchange_want}`)
                //   .fontSize(12)
                //   .fontColor('#666666')
              }
            }
          }
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.SpaceBetween)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')

      // 分割线
      Divider()
        .strokeWidth(1)
        .color('#F0F0F0')
        .width('100%')

      // 交易类型
      Row({ space: 8 }) {
        Text('交易类型')
          .fontSize(14)
          .fontColor('#666666')
          .width(80)

        Text(this.tradeType === 1 ? '购买' : '交换')
          .fontSize(14)
          .fontColor('#333333')
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .textAlign(TextAlign.End)
      }
      .width('100%')

      // 卖家信息
      Row({ space: 8 }) {
        Text('卖家')
          .fontSize(14)
          .fontColor('#666666')
          .width(80)

        Text(this.merchantInfo.user_nickname)
          .fontSize(14)
          .fontColor('#333333')
          .layoutWeight(1)
          .textAlign(TextAlign.End)
      }
      .width('100%')
    }
    .width('100%')
    .backgroundColor(Color.White)
    .padding(16)
    .borderRadius(12)
    .shadow({ radius: 8, color: '#00000010', offsetY: 2 })
    .margin({ top: 12 })
  }

  // 交易信息表单
  @Builder
  buildTradeForm() {
    Column({ space: 16 }) {
      Text('交易信息')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor('#333333')
        .width('100%')
        .textAlign(TextAlign.Start)

      // 价格输入框（购买时显示）
      if (this.tradeType === 1) {
        Column({ space: 8 }) {
          Row() {
            Text('购买价格:')
              .fontSize(14)
              .fontColor('#666666')
              .width(80)

            TextInput({ placeholder: '请输入购买价格', text: this.applyPrice })
              .placeholderColor('#999999')
              .fontSize(14)
              .layoutWeight(1)
              .height(40)
              .backgroundColor('#F8F8F8')
              .borderRadius(8)
              .padding({ left: 12, right: 12 })
              .type(InputType.Number)
              .onChange((value: string) => {
                this.applyPrice = value;
              })
          }
          .width('100%')

          Text('提示：请输入您愿意支付的购买价格')
            .fontSize(12)
            .fontColor('#999999')
            .width('100%')
            .textAlign(TextAlign.Start)
        }
      }

      // 交换类型选择
      Column({ space: 8 }) {
        Row() {
          Text('交换类型:')
            .fontSize(14)
            .fontColor('#666666')
            .width(80)

          // 当面交换选项
          Row({ space: 8 }) {
            Radio({ value: 'faceToFace', group: 'exchangeType' })
              .checked(this.exchangeType === 1)
              .onChange((checked: boolean) => {
                if (checked) {
                  this.exchangeType = 1;
                }
              })
            Text(this.tradeType === 1? '自取' : '当面交换')
              .fontSize(14)
              .fontColor('#333333')
              .onClick(() => {
                this.exchangeType = 1;
              })
          }
          .layoutWeight(1)

          // 邮寄交换选项
          Row({ space: 8 }) {
            Radio({ value: 'mail', group: 'exchangeType' })
              .checked(this.exchangeType === 2)
              .onChange((checked: boolean) => {
                if (checked) {
                  this.exchangeType = 2;
                }
              })
            Text(this.tradeType === 1 ? '邮寄' : '邮寄交换')
              .fontSize(14)
              .fontColor('#333333')
              .onClick(() => {
                this.exchangeType = 2;
              })
          }
          .layoutWeight(1)
        }
        .width('100%')

        // 地址选择（当选择邮寄交换时显示）
        if (this.exchangeType === 2) {
          Column({ space: 8 }) {
            Row() {
              Text('邮寄地址:')
                .fontSize(14)
                .fontColor('#666666')
                .width(80)

              // 地址选择器
              Column() {
                if (this.addressList.length === 0) {
                  Text('暂无地址，请先添加地址')
                    .fontSize(14)
                    .fontColor('#999999')
                    .width('100%')
                    .textAlign(TextAlign.Start)
                    .padding({ top: 10, bottom: 10 })
                    .onClick(() => {
                      router.pushUrl({
                        url: 'pages/AddressEditPage',
                        params: { mode: 0 }
                      });
                    })
                } else {
                  // 显示选中的地址
                  Row({ space: 8 }) {
                    Text(`${this.selectedAddr.addr_name} ${this.selectedAddr.addr_phone} ${this.selectedAddr.addr_detail}`)
                      .fontSize(14)
                      .fontColor('#333333')
                      .layoutWeight(1)
                      .textAlign(TextAlign.Start)
                      .maxLines(2)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })

                    Image($r('app.media.down'))
                      .width(16)
                      .height(16)
                      .fillColor('#666666')
                  }
                  .width('100%')
                  .padding({ top: 10, bottom: 10 })
                  .onClick(() => {
                    this.showAddressPicker = true;
                  })
                }
              }
              .layoutWeight(1)
              .backgroundColor('#F8F8F8')
              .borderRadius(8)
              .padding({ left: 12, right: 12 })
              .onClick(() => {
                if (this.addressList.length > 0) {
                  this.showAddressPicker = true;
                }
              })
            }
            .width('100%')

            if (this.addressList.length === 0) {
              Text('提示：您还没有添加地址，请先添加地址')
                .fontSize(12)
                .fontColor('#FF3B30')
                .width('100%')
                .textAlign(TextAlign.Start)
            } else {
              Text('提示：请选择邮寄地址')
                .fontSize(12)
                .fontColor('#999999')
                .width('100%')
                .textAlign(TextAlign.Start)
            }
          }
          .margin({ top: 8 })
        }
      }

      // 交换物品输入框（交换时显示）
      if (this.tradeType === 2) {
        Column({ space: 8 }) {
          Row({ space: 5 }) {
            Text('交换物品:')
              .fontSize(14)
              .fontColor('#666666')
              .width(80)

            TextInput({ placeholder: '请输入您想交换的物品', text: this.applyItem })
              .placeholderColor('#999999')
              .fontSize(14)
              .layoutWeight(1)
              .height(40)
              .backgroundColor('#F8F8F8')
              .borderRadius(8)
              .padding({ left: 12, right: 12 })
              .onChange((value: string) => {
                this.applyItem = value;
              })
          }
          .width('100%')

          Text('提示：请输入您想用于交换的物品')
            .fontSize(12)
            .fontColor('#999999')
            .width('100%')
            .textAlign(TextAlign.Start)
        }
      }

      // 备注输入框
      Column({ space: 8 }) {
        // Row({ space: 8 }) {
        //
        // }
        // .width('100%')
        Text('申请备注:')
          .fontSize(14)
          .fontColor('#666666')
          .width(80)

        TextArea({ placeholder: '请输入备注信息（选填）', text: this.applyDesc })
          .placeholderColor('#999999')
          .fontSize(14)
          .backgroundColor('#F8F8F8')
          .borderRadius(8)
          .height(100)
          .padding({ left: 12, right: 12 })
          .onChange((value: string) => {
            this.applyDesc = value;
          })

        Text('提示：您可以向卖家说明您的交易意愿')
          .fontSize(12)
          .fontColor('#999999')
          .width('100%')
          .textAlign(TextAlign.Start)
      }
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .backgroundColor(Color.White)
    .padding(16)
    .borderRadius(12)
    .shadow({ radius: 8, color: '#00000010', offsetY: 2 })
    .margin({ top: 12 })
    .alignItems(HorizontalAlign.Start)
  }

  // 交易提示信息
  @Builder
  buildTradeTips() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Image($r('app.media.warning'))
          .width(16)
          .height(16)
          .fillColor('#FFA500')

        Text('交易提示')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333333')
      }
      .width('100%')

      Text('1. 提交申请后，卖家将在24小时内处理您的请求')
        .fontSize(12)
        .fontColor('#666666')
        .width('100%')
        .textAlign(TextAlign.Start)

      Text('2. 交易过程中请保持沟通，确保双方权益')
        .fontSize(12)
        .fontColor('#666666')
        .width('100%')
        .textAlign(TextAlign.Start)

      Text('3. 交易达成后，请及时完成支付或物品交换')
        .fontSize(12)
        .fontColor('#666666')
        .width('100%')
        .textAlign(TextAlign.Start)
    }
    .width('100%')
    .backgroundColor('#FFF9E6')
    .padding(16)
    .borderRadius(12)
    .border({ width: 1, color: '#FFE58F', style: BorderStyle.Solid })
    .margin({ top: 12 })
  }

  // 底部提交按钮
  @Builder
  buildSubmitButton() {
    Column() {
      Button() {
        if (this.isSubmitting) {
          LoadingProgress()
            .width(20)
            .height(20)
            .color(Color.White)
        } else {
          Text(this.tradeType === 1 ? '提交购买申请' : '提交交换申请')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(Color.White)
        }
      }
      .width('100%')
      .height(52)
      .backgroundColor(this.isSubmitting ? '#CCCCCC' : '#FF3B30')
      .borderRadius(12)
      .onClick(() => {
        if (!this.isSubmitting) {
          this.submitTrade();
        }
      })
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 24, top: 12 })
    .backgroundColor(Color.White)
    .border({ width: { top: 1 }, color: '#F0F0F0' })
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      Scroll() {
        Column() {
          // 商品信息卡片
          this.buildGoodsInfoCard()

          // 交易信息表单
          this.buildTradeForm()

          // 交易提示信息
          this.buildTradeTips()

          // 占位空间，给底部按钮留位置
          Blank()
            .height(80)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 0, bottom: 12 })
      }
      .scrollBar(BarState.Off)
      .layoutWeight(1)

      // 底部提交按钮
      this.buildSubmitButton()

      if (this.isSubmitting) {
        Column() {
          LoadingProgress()
            .color('#ff1987ff')
            .width(40)
            .height(40)
        }
        .width('100%')
        .height('100%')
        .position({x: 0, y: 0})
        .backgroundColor('#bfffffff')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }

      // 地址选择器弹窗
      if (this.showAddressPicker) {
        Column() {
          // 弹窗遮罩
          Blank()
            .width('100%')
            .height('30%')
            .backgroundColor('#8fc8c8c8')
            .onClick(() => {
              this.showAddressPicker = false;
            })

          // 地址选择器内容
          Column() {
            // 标题栏
            Stack(){
              Row({ space: 12 }) {
                Text('选择地址')
                  .fontSize(18)
                  .fontColor('#333333')
                  .fontWeight(FontWeight.Medium)
                  .layoutWeight(1)
                  .textAlign(TextAlign.Center)
              }
              .width('100%')
              .padding({ top: 10, bottom: 10 })

              Row(){
                Button(){
                  Image($r('app.media.add'))
                    .width(20)
                    .fillColor('#000')
                }
                .fontSize(14)
                .fontColor('#666666')
                .backgroundColor(Color.Transparent)
                .margin({top: 10})
                .onClick(() => {
                  router.pushUrl({
                    url: 'pages/AddressEditPage',
                    params: { mode: 0 }
                  });
                })
                Button(){
                  Image($r('app.media.delete'))
                    .width(20)
                    .fillColor('#000')
                }
                .fontSize(14)
                .fontColor('#666666')
                .backgroundColor(Color.Transparent)
                .margin({top: 10})
                .onClick(() => {
                  this.showAddressPicker = false;
                })
              }
              .width('100%')
              .padding({right: 10, left: 10})
              .justifyContent(FlexAlign.SpaceBetween)
            }
            .width('100%')
            .border({ width: { bottom: 1 }, color: '#E5E5E5', style: BorderStyle.Solid })
            .alignContent(Alignment.TopEnd)

            // 地址列表
            Scroll() {
              Column() {
                ForEach(this.addressList, (address: AddressInfo) => {
                  Column({ space: 8 }) {
                    Row({ space: 8 }) {
                      Radio({ value: address.addr_id.toString(), group: 'address' })
                        .checked(this.selectedAddrId === address.addr_id)
                        .onChange((checked: boolean) => {
                          if (checked) {
                            this.selectedAddrId = address.addr_id;
                          }
                        })
                      
                      Column({ space: 4 }) {
                        Row({ space: 8 }) {
                          Text(address.addr_name)
                            .fontSize(16)
                            .fontWeight(FontWeight.Medium)
                            .fontColor('#333333')
                          
                          Text(address.addr_phone)
                            .fontSize(14)
                            .fontColor('#666666')
                          
                          if (address.is_default === 1) {
                            Text('默认')
                              .fontSize(12)
                              .fontColor('#FFFFFF')
                              .backgroundColor('#FF3B30')
                              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                              .borderRadius(4)
                          }
                        }
                        .width('100%')

                        Row({ space: 8 }) {
                          Text(address.addr_detail)
                            .fontSize(14)
                            .fontColor('#666666')
                            .textAlign(TextAlign.Center)
                            .maxLines(1)
                            .textOverflow({ overflow: TextOverflow.Ellipsis })
                        }
                        .width('100%')
                        

                      }
                      .layoutWeight(1)
                    }
                    .width('100%')
                    .alignItems(VerticalAlign.Center)
                    .onClick(() => {
                      this.selectedAddrId = address.addr_id;
                    })
                  }
                  .width('100%')
                  .padding({ left: 10, right: 10, top: 10, bottom: 10 })
                  .backgroundColor(this.selectedAddrId === address.addr_id ? '#F0F8FF' : Color.White)
                  .border({
                    width: {bottom: 1},
                    color: '#ddd'
                  })
                })
              }
              .width('100%')
            }
            .scrollBar(BarState.Off)

            // 确认按钮
            Button() {
              Text('确认选择')
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor(Color.White)
            }
            .width('90%')
            .height(48)
            .backgroundColor('#FF3B30')
            .borderRadius(12)
            .margin({ bottom: 24, top: 12 })
            .onClick(() => {
              this.showAddressPicker = false;
            })
          }
          .width('100%')
          .height('70%')
          .backgroundColor(Color.White)
          .borderRadius(16)
          .shadow({ radius: 24, color: '#00000020', offsetY: 4 })
        }
        .width('100%')
        .height('100%')
        .position({ x: 0, y: 0 })
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}