import axios, { AxiosResponse, AxiosError, InternalAxiosRequestConfig } from '@ohos/axios';
import { AppStorageV2, router } from '@kit.ArkUI';
import { TokenStorage } from '../stores/User';
import { networkPreferences } from '../stores/UserPreferences';

function sanitizeHost(input: string): string {
  let host = (input || '').trim();
  if (host.startsWith('http://')) host = host.slice('http://'.length);
  if (host.startsWith('https://')) host = host.slice('https://'.length);
  host = host.replace(/\/+$/, '');
  const idx = host.indexOf('/');
  if (idx >= 0) host = host.slice(0, idx);
  return host;
}

function getBaseURL(): string {
  const host = sanitizeHost(networkPreferences.apiHost);
  const port = networkPreferences.apiPort || 3001;
  return `http://${host}:${port}`;
}

export let baseURL: string = getBaseURL();

const instance = axios.create({
  baseURL: getBaseURL(),
  timeout: 10000,
});

// 获取全局单例（建议在应用初始化时执行一次）
const tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!;

// 白名单接口：不需要 token 验证的接口
const whiteList: string[] = ['/login', '/register', '/user/change-password', '/goods/view', '/notice', '/goodsCate','/goods', '/goods/view'];

// 检查是否为白名单接口
function isWhiteListUrl(url: string | undefined): boolean {
  if (!url) return false;
  return whiteList.some(path => url.includes(path));
}

// 请求拦截器：添加token + 拦截未授权请求
instance.interceptors.request.use((config: InternalAxiosRequestConfig) => {
  config.baseURL = getBaseURL();
  const token = tokenStorage.token;
  // 如果 token 为空且不是白名单接口，跳转到登录页
  if (!token && !isWhiteListUrl(config.url)) {
    console.warn('请求拦截：token为空，跳转登录页');
    router.replaceUrl({
      url: 'pages/Login'
    });
    // 返回一个被拒绝的 Promise，阻止请求继续发送
    return Promise.reject(new Error('未登录，请先登录'));
  }

  if (token) {
    config.headers['Authorization'] = `Bearer ${token}`;
  }
  return config;
});

export function setApiEndpoint(host: string, port?: number) {
  const safeHost = sanitizeHost(host);
  const safePort = port && Number.isFinite(port) && port > 0 ? Math.floor(port) : 3001;
  networkPreferences.setApiEndpoint(safeHost, safePort);
  baseURL = getBaseURL();
  instance.defaults.baseURL = baseURL;
}

// 响应拦截器：统一处理错误
instance.interceptors.response.use(
  (response: AxiosResponse) => {
    return response;
  },
  (error: AxiosError) => {
    // 对响应错误做点什么
    // if (error.response?.status === 401) {
    //   // 检查是否是登录接口的401错误
    //   const isLoginRequest = error.config?.url?.includes('/login');
    //
    //   if (isLoginRequest) {
    //     // 登录接口的401错误，不要跳转，让调用方处理
    //     console.warn('登录失败：用户名或密码错误');
    //   } else {
    //     // 其他接口的401错误，说明token过期或无效
    //     console.error('token过期或无效，清理登录状态并跳转到登录页面');
    //
    //     // 清理token和持久化存储
    //     tokenStorage.clearToken();
    //
    //     // 跳转到登录页
    //     router.pushUrl({
    //       url: 'pages/Login'
    //     });
    //   }
    // }
    console.log('response', JSON.stringify(error.response))
    // return Promise.reject(error);
    return error.response
  }
);

export default instance;
