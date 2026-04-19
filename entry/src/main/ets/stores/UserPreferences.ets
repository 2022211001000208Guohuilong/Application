import { PersistenceV2 } from '@kit.ArkUI';
import { UserInfo } from '../models/global';

// 用户偏好设置类 - 用于持久化存储登录信息
@ObservedV2
export class UserPreferences {
  // 登录token
  @Trace token: string = '';

  // 用户ID
  @Trace userId: number = 0;

  // 用户信息
  @Trace userInfo: UserInfo = {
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
  };

  // 是否记住登录状态
  @Trace rememberLogin: boolean = false;

  // 登录时间戳（用于判断token是否过期）
  @Trace loginTime: number = 0;

  // token过期时间（单位：毫秒，默认7天）
  @Trace tokenExpiresIn: number = 7 * 24 * 60 * 60 * 1000;

  // 设置登录信息
  setLoginInfo(token: string, userId: number, userInfo: UserInfo, remember: boolean = true) {
    this.token = token;
    this.userId = userId;
    this.userInfo = userInfo;
    this.rememberLogin = remember;
    this.loginTime = new Date().getTime();
  }

  // 清除登录信息
  clearLoginInfo() {
    this.token = '';
    this.userId = 0;
    this.userInfo = {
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
    };
    this.rememberLogin = false;
    this.loginTime = 0;
  }

  // 检查是否已登录（有token且未过期）
  isLoggedIn(): boolean {
    if (!this.token || this.token.trim() === '') {
      return false;
    }

    // 如果不记住登录状态，则每次都需要重新登录
    if (!this.rememberLogin) {
      return false;
    }

    // 检查token是否过期
    const currentTime = new Date().getTime();
    const elapsedTime = currentTime - this.loginTime;

    // 如果登录时间无效或已过期
    if (this.loginTime === 0 || elapsedTime > this.tokenExpiresIn) {
      return false;
    }

    return true;
  }

  // 获取剩余有效时间（毫秒）
  getRemainingTime(): number {
    if (!this.isLoggedIn()) {
      return 0;
    }

    const currentTime = new Date().getTime();
    const elapsedTime = currentTime - this.loginTime;
    return Math.max(0, this.tokenExpiresIn - elapsedTime);
  }

  // 刷新登录时间（延长token有效期）
  refreshLoginTime() {
    if (this.isLoggedIn()) {
      this.loginTime = new Date().getTime();
    }
  }

  // 设置token过期时间（单位：天）
  setTokenExpiresIn(days: number) {
    this.tokenExpiresIn = days * 24 * 60 * 60 * 1000;
  }
}

// 创建持久化用户偏好设置实例
export const userPreferences: UserPreferences = PersistenceV2.connect(
  UserPreferences,
  'userLoginPreferences',
  () => new UserPreferences()
)!;

@ObservedV2
export class NetworkPreferences {
  @Trace apiHost: string = '10.32.62.156';
  @Trace apiPort: number = 3001;

  setApiEndpoint(host: string, port: number) {
    this.apiHost = host;
    this.apiPort = port;
  }
}

export const networkPreferences: NetworkPreferences = PersistenceV2.connect(
  NetworkPreferences,
  'networkPreferences',
  () => new NetworkPreferences()
)!;
