import { AppStorageV2, prompt, router } from '@kit.ArkUI';
import { changePassword } from '../services/ApiService';
import { TokenStorage } from '../stores/User';

interface ResParams {
  code: number;
  message: string;
}
@Entry
@ComponentV2
export struct ChangePasswordPage {
  @Local tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
  @Local oldPassword: string = '';
  @Local newPassword: string = '';
  @Local confirmPassword: string = '';
  @Local isLoading: boolean = false;
  @Local showOldPassword: boolean = false;
  @Local showNewPassword: boolean = false;
  @Local showConfirmPassword: boolean = false;

  // 验证密码格式
  validatePassword(password: string): boolean {
    return password.length >= 3; // 根据接口要求，密码长度至少3个字符
  }

  // 验证表单
  validateForm(): boolean {
    if (!this.oldPassword.trim()) {
      prompt.showToast({ message: '请输入旧密码', duration: 2000 });
      return false;
    }

    if (!this.newPassword.trim()) {
      prompt.showToast({ message: '请输入新密码', duration: 2000 });
      return false;
    }

    if (!this.validatePassword(this.newPassword)) {
      prompt.showToast({ message: '新密码长度至少为3个字符', duration: 2000 });
      return false;
    }

    if (this.newPassword !== this.confirmPassword) {
      prompt.showToast({ message: '两次输入的新密码不一致', duration: 2000 });
      return false;
    }

    if (this.oldPassword === this.newPassword) {
      prompt.showToast({ message: '新密码不能与旧密码相同', duration: 2000 });
      return false;
    }

    return true;
  }

  // 修改密码
  async submitChangePassword(): Promise<void> {
    if (!this.validateForm()) {
      return;
    }

    this.isLoading = true;
    try {
      const res: ResParams = await changePassword({
        user_id: this.tokenStorage.userId,
        old_password: this.oldPassword,
        new_password: this.newPassword
      });

      console.log('修改密码', JSON.stringify(res))
      if (res.code === 200) {
        prompt.showToast({ message: '密码修改成功', duration: 2000 });
        
        // 清空表单
        this.oldPassword = '';
        this.newPassword = '';
        this.confirmPassword = '';

        this.logout()
      } else {
        prompt.showToast({ message: res.message || '密码修改失败', duration: 2000 });
      }
    } catch (error) {
      console.error('修改密码失败:', error);
      prompt.showToast({ message: '网络错误，请重试', duration: 2000 });
    } finally {
      this.isLoading = false;
    }
  }

  // 退出登录
  async logout(): Promise<void> {
    // 使用新的clearToken方法，同时清理持久化存储
    this.tokenStorage.clearToken();
    // 使用replaceUrl替换当前页面，避免返回修改密码页面
    router.replaceUrl({
      url: 'pages/Login'
    })
  }

  // 顶部导航栏
  @Builder
  buildHeader() {
    Row({ space: 12 }) {
      // 返回按钮
      Button() {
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

      Text('修改密码')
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

  // 密码输入框组件
  @Builder
  buildPasswordInput(label: string, value: string, showPassword: boolean, onChange: (value: string) => void, onToggleVisibility: () => void) {
    Column({ space: 8 }) {
      Text(label)
        .fontSize(14)
        .fontColor('#666666')
        .width('100%')
        .textAlign(TextAlign.Start)

      Row({ space: 8 }) {
        TextInput({ 
          placeholder: `请输入${label}`,
          text: value
        })
        .placeholderColor('#999999')
        .fontSize(16)
        .layoutWeight(1)
        .height(48)
        .backgroundColor('#F8F8F8')
        .borderRadius(8)
        .padding({ left: 12, right: 12 })
        .type(showPassword ? InputType.Normal : InputType.Password)
        .onChange((value: string) => {
          onChange(value);
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  // 密码强度提示
  @Builder
  buildPasswordTips() {
    Column({ space: 8 }) {
      Text('密码要求：')
        .fontSize(12)
        .fontColor('#666666')
        .width('100%')
        .textAlign(TextAlign.Start)

      Row({ space: 4 }) {
        Image($r('app.media.complete'))
          .width(12)
          .height(12)
          .fillColor(this.newPassword.length >= 3 ? '#34C759' : '#CCCCCC')
        Text('至少3个字符')
          .fontSize(12)
          .fontColor(this.newPassword.length >= 3 ? '#34C759' : '#666666')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 4 }) {
        Image($r('app.media.complete'))
          .width(12)
          .height(12)
          .fillColor(this.newPassword !== this.oldPassword ? '#34C759' : '#CCCCCC')
        Text('不能与旧密码相同')
          .fontSize(12)
          .fontColor(this.newPassword !== this.oldPassword ? '#34C759' : '#666666')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 4 }) {
        Image($r('app.media.complete'))
          .width(12)
          .height(12)
          .fillColor(this.newPassword === this.confirmPassword && this.newPassword.length >= 3 ? '#34C759' : '#CCCCCC')
        Text('两次输入的新密码一致')
          .fontSize(12)
          .fontColor(this.newPassword === this.confirmPassword && this.newPassword.length >= 3 ? '#34C759' : '#666666')
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#F8F8F8')
    .borderRadius(8)
    .margin({ top: 8 })
  }

  // 提交按钮
  @Builder
  buildSubmitButton() {
    Button() {
      if (this.isLoading) {
        LoadingProgress()
          .width(20)
          .height(20)
          .color(Color.White)
      } else {
        Text('确认修改')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
      }
    }
    .width('100%')
    .height(52)
    .margin({ top: 24 })
    .backgroundColor(this.isLoading ? '#CCCCCC' : '#007AFF')
    .borderRadius(12)
    .enabled(!this.isLoading)
    .onClick(() => {
      if (!this.isLoading) {
        this.submitChangePassword();
      }
    })
  }

  build() {
    Column() {
      // 顶部导航栏
      this.buildHeader()

      Scroll() {
        Column({ space: 16 }) {
          // 表单区域
          Column({ space: 16 }) {
            Text('修改密码')
              .fontSize(18)
              .fontColor('#333333')
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .textAlign(TextAlign.Start)
              .margin({ top: 24 })

            // 旧密码输入
            this.buildPasswordInput(
              '旧密码',
              this.oldPassword,
              this.showOldPassword,
              (value: string) => { this.oldPassword = value; },
              () => { this.showOldPassword = !this.showOldPassword; }
            )

            // 新密码输入
            this.buildPasswordInput(
              '新密码',
              this.newPassword,
              this.showNewPassword,
              (value: string) => { this.newPassword = value; },
              () => { this.showNewPassword = !this.showNewPassword; }
            )

            // 确认新密码输入
            this.buildPasswordInput(
              '确认新密码',
              this.confirmPassword,
              this.showConfirmPassword,
              (value: string) => { this.confirmPassword = value; },
              () => { this.showConfirmPassword = !this.showConfirmPassword; }
            )

            // 密码强度提示
            this.buildPasswordTips()

            // 提交按钮
            this.buildSubmitButton()
          }
          .width('100%')
          .padding({ left: 16, right: 16 })
          .backgroundColor(Color.White)
          .borderRadius(12)
          .margin({ top: 12, left: 16, right: 16 })

          // 安全提示
          Column({ space: 8 }) {
            Row({ space: 8 }) {
              Image($r('app.media.warning'))
                .width(16)
                .height(16)
                .fillColor('#FF9500')
              
              Text('安全提示')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor('#333333')
            }
            .width('100%')

            Text('1. 请确保密码长度至少为3个字符')
              .fontSize(12)
              .fontColor('#666666')
              .width('100%')
              .textAlign(TextAlign.Start)

            Text('2. 建议使用字母、数字和符号的组合')
              .fontSize(12)
              .fontColor('#666666')
              .width('100%')
              .textAlign(TextAlign.Start)

            Text('3. 修改密码后，请妥善保管新密码')
              .fontSize(12)
              .fontColor('#666666')
              .width('100%')
              .textAlign(TextAlign.Start)
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFF9E6')
          .borderRadius(12)
          .border({ width: 1, color: '#FFE58F', style: BorderStyle.Solid })
          .margin({ top: 12, left: 16, right: 16 })

          // 占位空间
          Blank()
            .height(80)
        }
        .width('100%')
      }
      .scrollBar(BarState.Off)
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}