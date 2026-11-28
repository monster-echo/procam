import { common } from '@kit.AbilityKit';
import { formBindingData, formInfo, formProvider } from '@kit.FormKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Formatters } from '../common/Formatters';
import { FormSnapshot } from '../common/Types';

const LOG_TAG: string = 'ProCamForm';

export class FormService {
  static binding(snapshot: FormSnapshot): formBindingData.FormBindingData {
    const payload: Record<string, string | number | boolean> = {
      'projectName': snapshot.projectName,
      'todayCount': snapshot.todayCount,
      'shortCode': snapshot.shortCode,
      'signed': snapshot.signed,
      'updatedText': snapshot.lastCaptureAt > 0 ? Formatters.shortTime(snapshot.lastCaptureAt) : '尚未拍摄',
      'signedText': snapshot.signed ? 'HUKS 已签名' : '未签名'
    };
    return formBindingData.createFormBindingData(payload);
  }

  static async push(context: common.UIAbilityContext, snapshot: FormSnapshot): Promise<void> {
    try {
      const forms: formInfo.RunningFormInfo[] = await formProvider.getPublishedRunningFormInfos();
      if (forms.length === 0) return;
      const binding = FormService.binding(snapshot);
      for (let i = 0; i < forms.length; i++) {
        try {
          await formProvider.updateForm(forms[i].formId, binding);
        } catch (e) {
          hilog.debug(0x0001, LOG_TAG, 'update form failed: %{public}s', JSON.stringify(e));
        }
      }
    } catch (e) {
      hilog.debug(0x0001, LOG_TAG, 'running forms unavailable: %{public}s', JSON.stringify(e));
    }
  }
}
