import { Message, UserInfo } from "../models/global"
import { userPreferences } from "./UserPreferences"

// 定义 Token 存储类
@ObservedV2
export class TokenStorage {
  @Trace token: string = ''
  @Trace userId: number = 0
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
  }
  @Trace user_nickname: string = ''
  @Trace user_avatar: string = ''
  @Trace introduction: string = ''
  @Trace isMessageDataChange: boolean = false
  @Trace messageCount: number = 0
  @Trace isMineDataChange: boolean = false
  @Trace isAddressDataChange: boolean = false
  @Trace rememberLogin: boolean = false
  @Trace currentTabIndex: number = 0
  @Trace latestChat: Message = {
    chat_id: 0,
    goods_id:0,
    from_user_id: 0,
    to_user_id: 0,
    chat_content: '',
    chat_type: 0,
    is_read: 0,
    create_time: ''
  }
  @Trace form_user_avatar: string = ''
  @Trace form_user_name: string = ''

  // 设置token和用户信息，同时保存到持久化存储
  setToken(newToken: string, userId?: number, userInfo?: UserInfo, remember: boolean = true) {
    this.token = newToken
    this.rememberLogin = remember
    
    if (userId !== undefined) {
      this.userId = userId
    }
    
    if (userInfo !== undefined) {
      this.userInfo = userInfo
    }
    
    // 保存到持久化存储（无论remember参数如何，都保存token和用户信息）
    const saveUserId = userId !== undefined ? userId : this.userId
    const saveUserInfo = userInfo !== undefined ? userInfo : this.userInfo
    userPreferences.setLoginInfo(newToken, saveUserId, saveUserInfo, remember)
  }
  
  // 清除token，同时清除持久化存储
  clearToken() {
    this.token = ''
    this.userId = 0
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
    }
    this.rememberLogin = false
    
    // 清除持久化存储
    userPreferences.clearLoginInfo()
  }
  
  // 从持久化存储加载登录信息
  loadFromPreferences() {
    // 总是尝试从持久化存储加载数据
    if (userPreferences.token && userPreferences.token.trim() !== '') {
      this.token = userPreferences.token
      this.userId = userPreferences.userId
      this.userInfo = userPreferences.userInfo
      this.rememberLogin = userPreferences.rememberLogin
      return true
    }
    return false
  }
  
  // 检查是否已登录（包含持久化存储检查）
  isLoggedIn(): boolean {
    // 先检查内存中的token
    if (this.token && this.token.trim() !== '') {
      return true
    }
    
    // 如果内存中没有token，检查持久化存储
    return userPreferences.isLoggedIn()
  }
  
  // 刷新登录状态（延长有效期）
  refreshLogin() {
    if (this.token && this.token.trim() !== '' && this.rememberLogin) {
      userPreferences.refreshLoginTime()
    }
  }
}