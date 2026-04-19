import { AbilityConstant, ConfigurationConstant, UIAbility, Want, abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppStorageV2, window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { TokenStorage } from '../stores/User';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    
    // 申请位置权限
    this.requestLocationPermissions();
    
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    const tokenStorage: TokenStorage = AppStorageV2.connect(TokenStorage, 'TOKEN', () => new TokenStorage())!
    
    // 尝试从持久化存储加载登录信息
    const hasLoginInfo = tokenStorage.loadFromPreferences();
    if (hasLoginInfo) {
      hilog.info(DOMAIN, 'EntryAbility', '从持久化存储加载登录信息成功');
      hilog.info(DOMAIN, 'EntryAbility', `用户ID: ${tokenStorage.userId}, Token: ${tokenStorage.token ? '已设置' : '未设置'}`);
    } else {
      hilog.info(DOMAIN, 'EntryAbility', '持久化存储中没有有效的登录信息');
    }

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }

  // 申请位置权限
  private requestLocationPermissions(): void {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const permissions: Array<Permissions> = [
        'ohos.permission.APPROXIMATELY_LOCATION',
        'ohos.permission.LOCATION'
      ];

      atManager.requestPermissionsFromUser(this.context, permissions)
        .then((data) => {
          hilog.info(DOMAIN, 'EntryAbility', `位置权限申请结果: ${JSON.stringify(data)}`);
        })
        .catch((err: BusinessError) => {
          hilog.error(DOMAIN, 'EntryAbility', `位置权限申请失败: ${JSON.stringify(err)}`);
        });
    } catch (err) {
      hilog.error(DOMAIN, 'EntryAbility', `权限申请异常: ${JSON.stringify(err)}`);
    }
  }
}