import { describe, it, expect } from '@ohos/hypium';
import { Formatters } from '../../../main/ets/common/Formatters';
import { PoseLibrary } from '../../../main/ets/services/PoseLibrary';
import { ColorCardLibrary } from '../../../main/ets/services/ColorCardLibrary';
import { WatermarkService } from '../../../main/ets/services/WatermarkService';

export default function proCamTest() {
  describe('ProCamUnit', () => {
    it('formatsCoordinatesAndScore', 0, () => {
      expect(Formatters.coord(30.5731, 104.0612).indexOf('30.5731') >= 0).assertTrue();
      expect(Formatters.score(88)).assertEqual('88');
      expect(Formatters.bytes(2048)).assertEqual('2.0 KB');
    });

    it('hasPoseLibrary', 0, () => {
      expect(PoseLibrary.all().length >= 30).assertTrue();
      expect(PoseLibrary.categories().length >= 5).assertTrue();
      expect(PoseLibrary.byId(PoseLibrary.all()[0].id).id.length > 0).assertTrue();
    });

    it('scoresPoseDeterministically', 0, () => {
      const pose = PoseLibrary.all()[0];
      const a = PoseLibrary.scoreFor(pose.id, 90, 0.2);
      const b = PoseLibrary.scoreFor(pose.id, 90, 0.2);
      expect(a).assertEqual(b);
      expect(a >= 32 && a <= 99).assertTrue();
    });

    it('hasColorCards', 0, () => {
      expect(ColorCardLibrary.all().length >= 30).assertTrue();
      expect(ColorCardLibrary.categories().length >= 6).assertTrue();
      expect(ColorCardLibrary.matrixFor('original', 1).length).assertEqual(20);
    });
  });
}

export function proCamIntegrationTest() {
  describe('ProCamIntegration', () => {
    it('combinesPoseColorAndProofCode', 0, () => {
      const pose = PoseLibrary.all()[0];
      const score = PoseLibrary.scoreFor(pose.id, 88, 0.15);
      const matrix = ColorCardLibrary.matrixFor('vivid', 0.5);
      const code = WatermarkService.makeShortCode('A1B2C3D4');
      expect(score >= 32 && score <= 99).assertTrue();
      expect(matrix.length).assertEqual(20);
      expect(code).assertEqual('PC-A1B2-C3D4');
    });
  });
}
