import { formBindingData, FormExtensionAbility, formInfo, formProvider } from '@kit.FormKit';
import { preferences } from '@kit.ArkData';
import { Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppConstants } from '../common/Constants';
import { FormSnapshot } from '../common/Types';
import { FormService } from '../services/FormService';

const LOG_TAG: string = 'ProCamFormAbility';

export default class EntryFormAbility extends FormExtensionAbility {
  private readSnapshot(): FormSnapshot {
    try {
      const store = preferences.getPreferencesSync(this.context, { name: AppConstants.PREFS_NAME });
      const raw = store.getSync('form_snapshot_v1', '') as string;
      if (raw.length > 0) return JSON.parse(raw) as FormSnapshot;
    } catch (e) {
      hilog.warn(0x0001, LOG_TAG, 'snapshot read failed: %{public}s', JSON.stringify(e));
    }
    return {
      projectName: '锦江三期B2',
      todayCount: 0,
      shortCode: 'PC-——-——',
      lastCaptureAt: 0,
      signed: false,
      updatedAt: Date.now()
    };
  }

  onAddForm(want: Want): formBindingData.FormBindingData {
    return FormService.binding(this.readSnapshot());
  }

  onUpdateForm(formId: string): void {
    formProvider.updateForm(formId, FormService.binding(this.readSnapshot())).catch((e: Error) => {
      hilog.warn(0x0001, LOG_TAG, 'updateForm failed: %{public}s', e.message);
    });
  }

  onFormEvent(formId: string, message: string): void {
    if (message === 'refresh') {
      this.onUpdateForm(formId);
    }
  }

  onAcquireFormState(want: Want): formInfo.FormState {
    return formInfo.FormState.READY;
  }
}
