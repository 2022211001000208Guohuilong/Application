// 资源工具类，用于管理图标资源
export class ResourceUtil {
  // 获取图标资源
  static getIconResource(iconName: string): Resource {
    const iconMap: Record<string, Resource> = {
      'home': $r('app.media.icon'),
      'location': $r('app.media.icon'),
      'add': $r('app.media.icon'),
      'message': $r('app.media.icon'),
      'user': $r('app.media.icon'),
      'search': $r('app.media.ic_search'),
      'notification': $r('app.media.icon'),
      'settings': $r('app.media.icon'),
      'arrow_left': $r('app.media.icon'),
      'arrow_right': $r('app.media.icon'),
      'arrow_up': $r('app.media.icon'),
      'arrow_down': $r('app.media.icon'),
      'filter': $r('app.media.icon'),
      'favorite': $r('app.media.icon'),
      'share': $r('app.media.icon'),
      'send': $r('app.media.icon'),
      'close': $r('app.media.icon'),
      'more': $r('app.media.icon'),
      'empty': $r('app.media.icon'),
      'search_empty': $r('app.media.icon'),
      'default_avatar': $r('app.media.icon'),
      'ic_default_avatar': $r('app.media.icon')
    };

    return iconMap[iconName] || $r('app.media.icon');
  }

  // 获取颜色资源
  static getColorResource(colorName: string): ResourceColor | string {
    const colorMap: Record<string, ResourceColor | string> = {
      'primary': '#007AFF',
      'success': '#34C759',
      'warning': '#FF9500',
      'danger': '#FF3B30',
      'text_primary': '#333333',
      'text_secondary': '#666666',
      'text_tertiary': '#999999',
      'background': '#F5F5F5',
      'border': '#E5E5E5',
      'white': Color.White,
      'black': Color.Black
    };

    return colorMap[colorName] || '#333333';
  }
}