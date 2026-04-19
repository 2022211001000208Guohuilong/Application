import { Message, ChatSession, UserInfo, GoodsInfo } from '../models/global';
import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { sendChatMessage, markChatAsRead, getUserInfo, getChatList, getGoodsInfo } from '../services/ApiService';
import photoAccessHelper from '@ohos.file.photoAccessHelper';
import { TokenStorage } from '../stores/User';
import { GoodsStorage } from '../stores/Goods';

// 路由参数接口
interface RouterParams {
  chatUserId: number;
  goodsId: number;
}

interface Data {
  chat_id: number
}
interface resData{
  code:number,
  message: string,
  data?: Data[]
}

interface MessageResult{
  code:number,
  message: string,
  data?: Message[]
}

interface User{
  code:number,
  message: string,
  data?: UserInfo
}

interface Goods{
  code:number,
  message: string,
  data?: GoodsInfo
}
@Entry
@ComponentV2
export struct ChatPage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local goodsStorage: GoodsStorage = AppStorageV2.connect(GoodsStorage, 'GOODS', () => new GoodsStorage())!
  @Local session: ChatSession | null = null;
  @Local inputMessage: string = '';
  @Local isLoading: boolean = false;
  @Local isSending: boolean = false;
  @Local showTradeActions: boolean = false;
  @Local showImagePicker: boolean = false;
  @Local chatUserInfo: UserInfo = {
    user_id: 0,
    user_account: '',
    user_nickname: '',
    user_avatar: '',
    introduction: '',
    user_lng: 0,
    user_lat: 0,
    user_status: '',
    create_time: '',
    update_time: '',
  }
  @Local chatList: Message[] = []
  @Local goodsId: number = 0
  @Local chatType: 1 | 2 = 1
  @Local selectedImage: string = '';
  @Local chatGoodsInfo: GoodsInfo = {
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
  @Local imageUrls: string[] = [];

  async aboutToAppear(): Promise<void> {
    await this.loadData();
    this.stopInterval()
    this.startInterval()
  }

  // 捕获系统返回键事件
  onBackPress(): boolean {
    // this.tokenStorage.isMessageDataChange = true;
    markChatAsRead(this.chatUserInfo.user_id, this.tokenStorage.userId)
    return false; // 返回false表示使用默认返回逻辑
  }

  @Monitor('selectedImage')
  async getSelectedImage() {
    if (this.selectedImage !== '') {
      this.chatList.unshift({
        chat_id: 0,
        goods_id: this.goodsId,
        from_user_id: this.tokenStorage.userInfo.user_id,
        to_user_id: this.chatUserInfo.user_id,
        chat_content: this.selectedImage,
        chat_type: this.chatType,
        is_read: 1,
        create_time: (new Date()).toString()
      })
      await this.sendMessage()
    }
  }

  private intervalId: number = 0;

  // 启动定时任务
  startInterval() {
    this.intervalId = setInterval(async () => {
      await this.loadData();
    }, 1500);
  }

  // 停止定时任务
  stopInterval() {
    if (this.intervalId !== 0) {
      clearInterval(this.intervalId);
      this.intervalId = 0;
    }
  }

  // 异步加载数据
  async loadData() {
    // this.isLoading = true;
    try {
      const params = router.getParams() as RouterParams;
      if (params) {
        const chatUserId = params.chatUserId;
        const userInfoRes: User = await getUserInfo(chatUserId);
        this.chatUserInfo = userInfoRes.data!
        const res: MessageResult = await getChatList(this.tokenStorage.userInfo.user_id);
        const chatList = res.data || []
        this.chatList = chatList.filter((item) => item.from_user_id === this.chatUserInfo.user_id || item.to_user_id === this.chatUserInfo.user_id) || []
        // this.chatList = params.chatList?.filter((item) => item.from_user_id === this.chatUserInfo.user_id || item.to_user_id === this.chatUserInfo.user_id) || []
        // this.chatList = [...list].reverse()
        this.goodsId = params.goodsId!
        await this.loadGoodsInfo()
        // console.log('数据', JSON.stringify(this.chatGoodsInfo))
      }
    } catch (error) {
      console.error('加载商品数据失败:', error);
    } finally {
      this.isLoading = false;
    }
  }

  //加载商品信息
  async loadGoodsInfo() {
    const res: Goods = await getGoodsInfo(this.goodsId)
    if (res.code === 200) {
      this.chatGoodsInfo = res.data!
      this.initializeImageUrls()
    } else {
      console.log('获取失败')
    }
  }

  async sendMessage(): Promise<void> {
    try{
      const res: resData = await sendChatMessage(this.goodsId, this.tokenStorage.userInfo.user_id, this.chatUserInfo.user_id, this.chatType === 1? this.inputMessage.trim() : this.selectedImage, this.chatType)
      if (res.code === 200) {
        this.inputMessage = ''
        this.chatType = 1
        this.selectedImage = ''
        console.log('发送成功')
      } else {
        console.log('发送失败')
      }
    } catch (error) {
      console.error('发送消息失败:', error);
    } finally {
      this.isSending = false;
    }
  }

  // 图片选择
  async selectImage(): Promise<void> {
    try {
      const photoSelectOptions: photoAccessHelper.PhotoSelectOptions = {
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1 // 最多选择5张图片
      };

      const photoViewPicker = new photoAccessHelper.PhotoViewPicker();
      const result = await photoViewPicker.select(photoSelectOptions);

      if (result.photoUris && result.photoUris.length > 0) {
        // const newImages: string = result.photoUris.map((uri: string, index: number) => (
        //   uri
        // ));
        const newImage: string = result.photoUris[0]
        // 使用concat而不是spread操作符
        this.selectedImage = this.selectedImage.concat(newImage);
      }
    } catch (error) {
      console.error('选择图片失败:', error);
      prompt.showToast({ message: '图片选择失败' });
    }
  }

  // 初始化图片URL列表
  initializeImageUrls() {
    this.imageUrls = [];
    if (this.chatGoodsInfo.goods_pic) {
      // 支持多图（这里假设goods_pic是逗号分隔的URL字符串）
      const pics = this.chatGoodsInfo.goods_pic.split(',').map(pic => pic.trim()).filter(pic => pic);
      if (pics.length > 0) {
        this.imageUrls = pics;
      } else {
        this.imageUrls = [this.chatGoodsInfo.goods_pic];
      }
    }
  }

  // 发起交易
  // async initiateTrade(): Promise<void> {
  //   try {
  //     if (this.params.sessionId) {
  //       // 模拟API调用
  //       await new Promise<void>(resolve => setTimeout(resolve, 500));
  //
  //       this.showToast('交易请求已发送');
  //       this.showTradeActions = false;
  //
  //       // 发送交易消息
  //       const tradeMessage: ExtendedMessage = {
  //         message_id: Date.now().toString(),
  //         sender_id: 1,
  //         receiver_id: this.params.targetUserId || 2,
  //         content: '已发起交易请求，请确认',
  //         send_time: new Date().toISOString(),
  //         message_type: 'text',
  //         is_read: 0
  //       };
  //
  //       this.messages = [...this.messages, tradeMessage];
  //     }
  //   } catch (error) {
  //     console.error('发起交易失败:', error);
  //     this.showToast('操作失败，请重试');
  //   }
  // }

  @Builder
  buildHeader() {
    Row({ space: 12 }) {
      // 返回按钮
      Image($r('app.media.back'))
        .width(20)
        .position({x:0, y: 0})
        .onClick(async () => {
          // this.tokenStorage.isMessageDataChange = true
          await markChatAsRead(this.chatUserInfo.user_id, this.tokenStorage.userId)
          router.back()
        })

      Text(this.chatUserInfo.user_nickname)
        .fontSize(16)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)

      // 交易操作按钮
      // Button() {
      //   Image($r('app.media.ic_more'))
      //     .width(24)
      //     .height(24)
      //     .fillColor('#666666')
      // }
      // .backgroundColor(Color.Transparent)
      // .onClick(() => {
      //   this.showTradeActions = !this.showTradeActions;
      // })
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(Color.White)
    .border({ width: { bottom: 1 }, color: '#E5E5E5', style: BorderStyle.Solid })
    .justifyContent(FlexAlign.Center)
  }

  //商品信息
  @Builder
  buildGoodsInfoHeader() {
    Row({ space: 15 }) {
      Row({ space: 15 }) {
        Column() {
          Image(this.imageUrls[0] || $r('app.media.null'))
            .objectFit(ImageFit.Cover)
            .borderRadius(5)
        }
        .width(45)
        .height(45)
        .borderRadius(5)

        Column() {
          Text(this.chatGoodsInfo.goods_name)
            .fontSize(14)
            .fontColor('#000')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis})
          Row({space: 20}) {
            if (this.chatGoodsInfo.goods_type > 1) {
              Text(`￥${this.chatGoodsInfo.goods_price.toString()}`)
                .fontSize(12)
                .fontColor('#ffff0000')
            }
            if (this.chatGoodsInfo.goods_type !== 2) {
              Text(`${this.chatGoodsInfo.goods_type === 3? '可' : ''}${this.chatGoodsInfo.exchange_want}`)
                .fontSize(12)
                .fontColor('#ffff0000')
            }
          }.width('100%')

        }
        .height('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.SpaceBetween)
        .alignItems(HorizontalAlign.Start)
      }
      .height('100%')
      .layoutWeight(1)
      .onClick(async () => {
        await markChatAsRead(this.chatUserInfo.user_id, this.tokenStorage.userId)
        router.pushUrl({
          url: 'pages/GoodsDetailPage',
          params: { goods: JSON.stringify(this.chatGoodsInfo) as string }
        });
      })
      // if (this.tokenStorage.userId !== this.chatGoodsInfo.user_id) {
      //   Button(){
      //     Text('前往交易')
      //       .fontSize(10)
      //       .fontColor('#fff')
      //   }
      //     .width(60)
      //     .height(20)
      //   .backgroundColor('#ff30a3ff')
      // }
    }
    .width('100%')
    .height(55)
    .padding({ left: 10, right: 10, top: 5, bottom: 5 })
    .justifyContent(FlexAlign.SpaceBetween)
    .border({ width: { bottom: 1, top: 1 }, color: '#ffd7d7d7', style: BorderStyle.Solid })
    .backgroundColor('#cbffffff')
    .position({x:0, y: 42})
    .zIndex(99)
  }

  @Builder
  buildMessageList() {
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
    }
    // else if (!this.chatList.find((item) => item.from_user_id === this.chatUserInfo.user_id || item.to_user_id === this.chatUserInfo.user_id)) {
    //
    // }
    else {
      Column() {
        Scroll() {
          Column({ space: 12 }) {
            ForEach(this.chatList, (item: Message) => {
              this.buildMessageItem(item)
            })
          }
          .padding(16)
          .width('100%')
        }
        .scrollBar(BarState.Off)
        .scale({ y: -1 })
        .padding({bottom: 50})
      }
      .layoutWeight(1)

    }
  }

  @Builder
  buildMessageItem(chat: Message) {
    Row() {
      if (chat.from_user_id === this.tokenStorage.userInfo.user_id) {
        Row() {
          // 消息内容区域
          Column({ space: 4 }) {
            if (chat.chat_type === 2) {
              // 图片消息
              Column() {
                Image(chat.chat_content)
                  .width(200)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(8)
              }
              .backgroundColor('#007AFF20')
              .borderRadius(12)
              .padding(8)
            } else {
              // 文字消息
              Text(chat.chat_content)
                .fontSize(14)
                .fontColor(Color.White)
                .backgroundColor('#007AFF')
                .borderRadius(12)
                .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            }
            Text(this.formatTime(chat.create_time))
              .fontSize(10)
              .fontColor('#999999')
              .alignSelf(ItemAlign.End)
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.End)

          Image(this.tokenStorage.userInfo.user_avatar || $r('app.media.avatar2'))
            .width(32)
            .height(32)
            .borderRadius(16)
            .objectFit(ImageFit.Cover)
            .margin({ left: 8 })
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
        .justifyContent(FlexAlign.End)
      } else {
        Row() {
          Image(this.chatUserInfo.user_avatar || $r('app.media.avatar1'))
            .width(32)
            .height(32)
            .borderRadius(16)
            .objectFit(ImageFit.Cover)
            .margin({ right: 8 })
          Column({ space: 4 }) {
            // 消息内容区域
            if (chat.chat_type === 2) {
              // 图片消息
              Column() {
                Image(chat.chat_content)
                  .width(200)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(8)

                // if (message.content && message.content !== '[图片]') {
                //   Text(message.content)
                //     .fontSize(12)
                //     .fontColor('#666666')
                //     .margin({ top: 4 })
                // }
              }
              .backgroundColor(chat.from_user_id === this.tokenStorage.userInfo.user_id ? '#007AFF20' : '#F5F5F5')
              .borderRadius(12)
              .padding(8)
            } else {
              // 文字消息
              Text(chat.chat_content)
                .fontSize(14)
                .fontColor('#333333')
                .backgroundColor('#ffffffff')
                .borderRadius(12)
                .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            }

            Text(this.formatTime(chat.create_time))
              .fontSize(10)
              .fontColor('#999999')
              .alignSelf(ItemAlign.Start)
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
        .justifyContent(FlexAlign.Start)
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .rotate({ x: 1, angle: 180 })
  }

  @Builder
  buildInputBar() {
    Row({ space: 12 }) {
      // 输入框
      TextInput({ placeholder: '输入消息...', text: this.inputMessage })
        .placeholderColor('#999999')
        .fontSize(14)
        .layoutWeight(1)
        .height(38)
        .backgroundColor('#F5F5F5')
        .borderRadius(20)
        .padding({ left: 16, right: 16 })
        .layoutWeight(1)
        .onChange((value: string) => {
          this.inputMessage = value;
        })
        .onSubmit(() => {
          // this.sendMessage();
        })

      if (this.inputMessage.trim() === '') {
        // 图片选择按钮
        Button() {
          Image($r('app.media.add'))
            .width(38)
            .height(38)
            .fillColor('#ff3b3b3b')
        }
        .width(38)
        .height(38)
        .backgroundColor('#fff')
        .borderRadius(20)
        .onClick(() => {
          this.chatType =2
          this.selectImage();
        })
      } else {
        // 发送按钮
        Button() {
          Image($r('app.media.send'))
            .width(20)
            .height(20)
        }
        .width(38)
        .height(38)
        .backgroundColor((this.inputMessage.trim() || this.showImagePicker) && !this.isSending ? '#007AFF' : '#CCCCCC')
        .borderRadius(19)
        .padding({left: 2.5, bottom: 2.5})
        .onClick(() => {
          this.chatList.unshift({
            chat_id: 0,
            goods_id: this.goodsId,
            from_user_id: this.tokenStorage.userInfo.user_id,
            to_user_id: this.chatUserInfo.user_id,
            chat_content: this.inputMessage.trim(),
            chat_type: this.chatType,
            is_read: 1,
            create_time: (new Date()).toString()
          })
          this.sendMessage();
        })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 8, bottom: 8 })
    .backgroundColor(Color.White)
    .border({ width: 1, color: '#E5E5E5', style: BorderStyle.Solid })
  }

  @Builder
  buildTradeActions() {
    if (this.showTradeActions) {
      Stack() {
        // 遮罩层 - 使用Column包裹Blank
        Column() {
          Blank()
            .width('100%')
            .height('100%')
            .backgroundColor('#00000060')
            .onClick(() => {
              this.showTradeActions = false;
            })
        }

        // 操作面板
        Column({ space: 8 }) {
          Text('交易操作')
            .fontSize(16)
            .fontColor('#333333')
            .fontWeight(FontWeight.Bold)

          if (this.session?.trade_status === 'normal') {
            Button('发起交易')
              .fontSize(14)
              .fontColor(Color.White)
              .backgroundColor('#007AFF')
              .borderRadius(6)
              .width('100%')
              .height(36)
              .onClick(() => {
                // this.initiateTrade();
              })
          } else {
            Text(`当前状态：${this.getTradeStatusText(this.session?.trade_status || 'normal')}`)
              .fontSize(14)
              .fontColor('#666666')
          }

          Button('取消')
            .fontSize(14)
            .fontColor('#666666')
            .backgroundColor('#F5F5F5')
            .borderRadius(6)
            .width('100%')
            .height(36)
            .onClick(() => {
              this.showTradeActions = false;
            })
        }
        .width('80%')
        .padding(16)
        .backgroundColor(Color.White)
        .borderRadius(12)
        .alignSelf(ItemAlign.Center)
      }
      .width('100%')
      .height('100%')
      .position({ x: 0, y: 0 })
    }
  }

  // 格式化时间
  formatTime(timeString: string): string {
    const time = new Date(timeString);
    const now = new Date();
    const diff = now.getTime() - time.getTime();

    const minutes = Math.floor(diff / (1000 * 60));
    const hours = Math.floor(diff / (1000 * 60 * 60));
    const day = Math.floor(diff / (1000 * 60 * 60 * 24));

    if (minutes < 1) {
      return '刚刚';
    } else if (minutes < 60) {
      return `${minutes}分钟前`;
    } else if (hours < 24) {
      return `${hours}小时前`;
    } else if (day < 7) {
      return `${day}天前`;
    } else {
      // 自定义格式：年/月/日
      const year = time.getFullYear();
      const month = (time.getMonth() + 1).toString().padStart(2, '0'); // 月份从0开始，所以要+1
      const day = time.getDate().toString().padStart(2, '0');

      return `${year}/${month}/${day}`;
    }
  }

  // 获取交易状态文本
  getTradeStatusText(status: string): string {
    switch (status) {
      case 'pending': return '待确认';
      case 'confirmed': return '已确认';
      case 'completed': return '已完成';
      case 'cancelled': return '已取消';
      default: return '正常';
    }
  }

  build() {
    Stack() {
      Column() {
        // 头部
        this.buildHeader()

        this.buildGoodsInfoHeader()

        // 消息列表
        this.buildMessageList()

        // 输入栏
        this.buildInputBar()
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5F5F5')

      // 交易操作面板
      // this.buildTradeActions()
    }
    .width('100%')
    .height('100%')
  }
}