import { prompt, router } from '@kit.ArkUI';
import { draftData } from '../models/DraftData';
import { register } from '../services/ApiService';

interface Response {
  code: number;
  message: string;
  data: string[]
}

@Entry
@Component
struct Register {
  @State userName: string = ''
  @State password: string = ''
  @State confirmPassword: string = ''
  @State loading: boolean = false
  @State errorMsg: string = ''
  @State nowDate: number = new Date().getTime()

  aboutToDisappear() {
  }

  validateAndRegister(): void {
    this.errorMsg = '';

    // 基本验证
    if (this.userName.trim() === '') {
      this.errorMsg = '用户名不能为空';
      return;
    }

    if (this.password === '') {
      this.errorMsg = '密码不能为空';
      return;
    }

    if (this.password !== this.confirmPassword) {
      this.errorMsg = '两次输入的密码不一致';
      return;
    }

    this.registerWithBackend();
  }

  // 调用后端注册API.
  private async registerWithBackend() {
    this.loading = true;
    const res: Response = await register(this.userName, this.password)
    if (res.code === 200) {
      router.pushUrl({
        url: 'pages/Login'
      })
      // this.saveDraft()
    }
    console.log('数据', JSON.stringify(res))
    prompt.showToast({
      message: res.message,
      duration: 2000
    });
    this.loading = false;
  }

  // 保存草稿功能
  saveDraft(): void {
    try {
      draftData.user_account = this.userName;
      draftData.user_pwd = this.password;
      draftData.saveTime = new Date().getTime();

    } catch (error) {
      console.error('保存草稿失败:', error);
      prompt.showToast({
        message: '保存草稿失败',
        duration: 2000
      });
    }
  }

  build() {
    Column({ space: 20 }) {
      Text('注册')
        .fontSize(30)
        .fontWeight(700)

      if (this.errorMsg) {
        Text(this.errorMsg)
          .fontSize(14)
          .fontColor('#EF4444')
      }

      TextInput({
        placeholder: '请输入账号',
        text: $$this.userName
      })
        .width(300)
        .onChange((value: string) => {
          this.userName = value
        })

      TextInput({
        placeholder: '请输入密码',
        text: $$this.password,
      })
        .width(300)
        .type(InputType.Password)
        .onChange((value: string) => {
          this.password = value
        })

      TextInput({
        placeholder: '请再次输入密码',
        text: $$this.confirmPassword,
      })
        .width(300)
        .type(InputType.Password)
        .onChange((value: string) => {
          this.confirmPassword = value
        })
        .onSubmit(() => {
          this.validateAndRegister()
        })

      Button(this.loading ? '注册中...' : '注册')
        .width('80%')
        .enabled(!this.loading)
        .onClick(() => {
          this.validateAndRegister()
        })

      Row() {
        Text('已有账号？')
          .fontSize(14)
        Text('前往登录')
          .fontSize(14)
          .fontColor('#ff008fff')
          .onClick(() => {
            router.pushUrl({
              url: 'pages/Login'
            })
          })
      }
      .margin({ top: 20 })
    }
    .height('100%')
    .width('100%')
    .backgroundImage($r('app.media.background_img'))
    .backgroundImageSize(ImageSize.Cover)
    .justifyContent(FlexAlign.Center)
  }
}