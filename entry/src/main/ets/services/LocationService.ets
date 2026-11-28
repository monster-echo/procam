import { common } from '@kit.AbilityKit';
import { geoLocationManager } from '@kit.LocationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { LocationSnapshot, ProjectRecord } from '../common/Types';
import { PermissionService } from './PermissionService';

const LOG_TAG: string = 'ProCamLocation';

export class LocationService {
  static fallback(project: ProjectRecord | null): LocationSnapshot {
    if (project != null) {
      return {
        latitude: project.latitude,
        longitude: project.longitude,
        altitude: 498,
        address: project.address,
        source: 'MANUAL',
        weather: project.weather
      };
    }
    return {
      latitude: 30.5731,
      longitude: 104.0612,
      altitude: 498,
      address: '手动地址 · 请在工程水印中填写',
      source: 'NONE',
      weather: '多云 18℃'
    };
  }

  static async resolve(context: common.UIAbilityContext, project: ProjectRecord | null, enabled: boolean): Promise<LocationSnapshot> {
    if (!enabled) return LocationService.fallback(project);
    const granted = await PermissionService.isGranted(context, 'ohos.permission.LOCATION');
    if (!granted) return LocationService.fallback(project);
    try {
      const location = await Promise.race([
        geoLocationManager.getCurrentLocation(),
        new Promise<null>((resolve) => {
          setTimeout(() => resolve(null), 2600);
        })
      ]);
      if (location == null) return LocationService.fallback(project);
      let address = project != null ? project.address : '';
      try {
        const addresses = await geoLocationManager.getAddressesFromLocation({
          latitude: location.latitude,
          longitude: location.longitude,
          maxItems: 1,
          locale: 'zh-CN'
        });
        if (addresses.length > 0) {
          const a = addresses[0];
          const parts: string[] = [];
          if (a.administrativeArea) parts.push(a.administrativeArea);
          if (a.locality && a.locality !== a.administrativeArea) parts.push(a.locality);
          if (a.subLocality) parts.push(a.subLocality);
          if (a.roadName) parts.push(a.roadName);
          const text = parts.join(' · ');
          if (text.length > 0) address = text;
        }
      } catch (e) {
        hilog.debug(0x0001, LOG_TAG, 'reverse geocode unavailable: %{public}s', JSON.stringify(e));
      }
      return {
        latitude: location.latitude,
        longitude: location.longitude,
        altitude: location.altitude,
        address: address.length > 0 ? address : 'GPS 坐标已记录',
        source: 'GPS',
        weather: project != null ? project.weather : '多云 18℃'
      };
    } catch (e) {
      hilog.debug(0x0001, LOG_TAG, 'location unavailable: %{public}s', JSON.stringify(e));
      return LocationService.fallback(project);
    }
  }

  static coordinateText(snapshot: LocationSnapshot): string {
    return `${Math.abs(snapshot.latitude).toFixed(4)}°${snapshot.latitude >= 0 ? 'N' : 'S'} ` +
      `${Math.abs(snapshot.longitude).toFixed(4)}°${snapshot.longitude >= 0 ? 'E' : 'W'}`;
  }
}
