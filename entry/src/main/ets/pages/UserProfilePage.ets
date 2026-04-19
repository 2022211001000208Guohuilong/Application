import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { getUserInfo, updateUserInfo } from '../services/ApiService';
import { TokenStorage } from '../stores/User';
import { UpdateUserParams, UserInfo } from '../models/global';
import { photoAccessHelper } from '@kit.MediaLibraryKit';

interface User{
  code:number,
  message: string,
  data?: UserInfo
}

@Entry
@ComponentV2
export struct UserProfilePage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local userInfo: UserInfo = this.tokenStorage.userInfo;
  @Local isLoading: boolean = false;
  @Local isEditing: boolean = false;
  @Local avatarFile: string = this.tokenStorage.userInfo.user_avatar; // 头像文件路径

  async aboutToAppear(): Promise<void> {
    // await this.loadUserInfo();
  }

  // 保存用户信息
  async saveUserInfo(): Promise<void> {
    if (!this.userInfo.user_nickname.trim()) {
      prompt.showToast({ message: '请输入昵称', duration: 2000 });
      return;
    }

    this.isLoading = true;
    try {
      // 更新用户信息
      const updateParams: UpdateUserParams = {
        user_id: this.tokenStorage.userId,
        user_nickname: this.userInfo.user_nickname.trim(),
        user_avatar: this.avatarFile,
        introduction: this.userInfo.introduction.trim()
      };

      const res: User = await updateUserInfo(updateParams);
      if (res.code === 200) {
        // 更新本地存储的用户信息
        this.tokenStorage.userInfo.user_nickname = this.userInfo.user_nickname.trim();
        this.tokenStorage.userInfo.user_avatar = this.avatarFile;
        this.tokenStorage.userInfo.introduction = this.userInfo.introduction.trim();
        this.tokenStorage.user_nickname = this.userInfo.user_nickname.trim();
        this.tokenStorage.user_avatar = this.avatarFile;
        this.tokenStorage.introduction = this.userInfo.introduction.trim();
        this.userInfo = this.tokenStorage.userInfo
        prompt.showToast({ message: '保存成功', duration: 2000 });
        this.isEditing = false;
        this.avatarFile = '';
      } else {
        prompt.showToast({ message: res.message || '保存失败', duration: 2000 });
      }
    } catch (error) {
      console.error('保存用户信息失败:', error);
      prompt.showToast({ message: '网络错误，请重试', duration: 2000 });
    } finally {
      this.isLoading = false;
    }
  }

  // 图片选择
  async selectAvatar(): Promise<void> {
    try {
      const photoSelectOptions: photoAccessHelper.PhotoSelectOptions = {
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1 // 最多选择5张图片
      };

      const photoViewPicker = new photoAccessHelper.PhotoViewPicker();
      const result = await photoViewPicker.select(photoSelectOptions);

      if (result.photoUris && result.photoUris.length > 0) {
        this.avatarFile = result.photoUris[0]
      }
    } catch (error) {
      console.error('选择图片失败:', error);
      prompt.showToast({ message: '图片选择失败' });
    }
  }

  // 顶部导航栏
  @Builder
  buildHeader() {
    Stack(){
      Row() {
        Text('个人信息')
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

      Row() {
        // 返回按钮
        Button() {
          Image($r('app.media.back'))
            .width(20)
            .height(20)
        }
        .width(20)
        .height(20)
        .backgroundColor('#00ffffff')
        .zIndex(99)
        .onClick(() => {
          router.back();
        })

        Blank()

        // 编辑/保存按钮
        if (this.isEditing) {
          Button('保存')
            .fontSize(14)
            .fontColor('#007AFF')
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              this.saveUserInfo();
            })
            .enabled(!this.isLoading)
        } else {
          Button('编辑')
            .fontSize(14)
            .fontColor('#007AFF')
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              this.isEditing = true;
            })
        }
      }
      .width('100%')
      .padding({ left: 10 })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
  }

  // 头像编辑区域
  @Builder
  buildAvatarSection() {
    Column({ space: 12 }) {
      Text('头像')
        .fontSize(16)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .textAlign(TextAlign.Start)

      Row({ space: 16 }) {
        // 头像显示
        Stack() {
          Image(this.avatarFile || this.tokenStorage.userInfo.user_avatar || $r('app.media.avatar1'))
            .width(80)
            .height(80)
            .borderRadius(40)
            .objectFit(ImageFit.Cover)
          
          // 编辑遮罩
          if (this.isEditing) {
            Column() {
              Image($r('app.media.camera'))
                .width(24)
                .height(24)
                .fillColor('#c9dddddd')
              Text('更换')
                .fontSize(12)
                .fontColor('#c9dddddd')
            }
            .width('100%')
            .height('100%')
            .backgroundColor('#00000080')
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .borderRadius(40)
            .onClick(() => {
              this.selectAvatar();
            })
          }
        }
        .width(80)
        .height(80)

        // 头像说明
        Column({ space: 4 }) {
          Text('点击头像可更换')
            .fontSize(14)
            .fontColor('#666666')
          Text('建议尺寸：200x200像素')
            .fontSize(12)
            .fontColor('#999999')
        }
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.isEditing) {
        Row() {
          Text('头像URL:')
            .fontSize(14)
            .fontColor('#666666')
          TextInput({
            placeholder: '头像地址',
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
            })
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .margin({ top: 8, left: 16, right: 16 })
  }

  // 昵称编辑区域
  @Builder
  buildNicknameSection() {
    Column({ space: 12 }) {
      Text('昵称')
        .fontSize(16)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .textAlign(TextAlign.Start)

      if (this.isEditing) {
        TextInput({ 
          placeholder: '请输入昵称', 
          text: this.userInfo.user_nickname 
        })
        .placeholderColor('#999999')
        .fontSize(16)
        .width('100%')
        .height(48)
        .backgroundColor('#F8F8F8')
        .borderRadius(8)
        .padding({ left: 12, right: 12 })
        .onChange((value: string) => {
          this.userInfo.user_nickname = value;
        })
      } else {
        Text(this.userInfo.user_nickname || '未设置')
          .fontSize(16)
          .fontColor(this.userInfo.user_nickname ? '#333333' : '#999999')
          .width('100%')
          .height(48)
          .textAlign(TextAlign.Start)
          .backgroundColor('#F8F8F8')
          .borderRadius(8)
          .padding({ left: 12, right: 12 })
          .align(Alignment.Start)
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .margin({ top: 12, left: 16, right: 16 })
  }

  // 账号信息区域（只读）
  @Builder
  buildAccountSection() {
    Column({ space: 12 }) {
      Text('账号信息')
        .fontSize(16)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .textAlign(TextAlign.Start)

      // 账号
      Row({ space: 12 }) {
        Text('账号')
          .fontSize(14)
          .fontColor('#666666')
          .width(80)
        
        Text(this.userInfo.user_account)
          .fontSize(14)
          .fontColor('#333333')
          .layoutWeight(1)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })

      // 分割线
      Divider()
        .strokeWidth(1)
        .color('#F0F0F0')
        .width('100%')

      // 用户ID
      Row({ space: 12 }) {
        Text('用户ID')
          .fontSize(14)
          .fontColor('#666666')
          .width(80)
        
        Text(this.userInfo.user_id.toString())
          .fontSize(14)
          .fontColor('#333333')
          .layoutWeight(1)
          .textAlign(TextAlign.End)
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .margin({ top: 12, left: 16, right: 16 })
  }

  // 个人简介编辑区域
  @Builder
  buildIntroductionSection() {
    Column({ space: 12 }) {
      Text('个人简介')
        .fontSize(16)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)
        .width('100%')
        .textAlign(TextAlign.Start)

      if (this.isEditing) {
        TextArea({ 
          placeholder: '请输入个人简介（选填）', 
          text: this.userInfo.introduction 
        })
        .placeholderColor('#999999')
        .fontSize(14)
        .width('100%')
        .height(100)
        .backgroundColor('#F8F8F8')
        .borderRadius(8)
        .padding({ left: 12, right: 12 })
        .onChange((value: string) => {
          this.userInfo.introduction = value;
        })
      } else {
        Text(this.userInfo.introduction || '这个人很懒，什么都没写~')
          .fontSize(14)
          .fontColor(this.userInfo.introduction ? '#333333' : '#999999')
          .width('100%')
          .textAlign(TextAlign.Start)
          .backgroundColor('#F8F8F8')
          .borderRadius(8)
          .padding({ left: 12, right: 12, top: 12, bottom: 12 })
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(12)
    .margin({ top: 12, left: 16, right: 16 })
  }

  // 加载状态
  @Builder
  buildLoading() {
    if (this.isLoading) {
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
  }

  build() {
    Stack() {
      Column() {
        // 顶部导航栏
        this.buildHeader()

        Scroll() {
          Column() {
            // 头像编辑
            this.buildAvatarSection()

            // 昵称编辑
            this.buildNicknameSection()

            // 账号信息
            this.buildAccountSection()

            // 个人简介
            this.buildIntroductionSection()

            // 占位空间
            Blank()
              .height(80)
          }
          .width('100%')
          .padding({ top: 0, bottom: 12, left: 10, right: 10 })
        }
        .scrollBar(BarState.Off)
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5F5F5')

      // 加载状态
      this.buildLoading()
    }
    .width('100%')
    .height('100%')
  }
}