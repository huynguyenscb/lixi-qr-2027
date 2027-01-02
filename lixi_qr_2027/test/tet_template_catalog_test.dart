import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lixi_qr_2027/features/canvas_editor/application/canvas_controller.dart';
import 'package:lixi_qr_2027/features/canvas_editor/domain/tet_template.dart';

void main() {
  group('TetTemplate catalog (8 Free + 30 VIP)', () {
    test('contains 8 legacy free templates and 30 VIP templates across 3 groups', () {
      expect(TetTemplate.builtIns.length, 38);
      expect(TetTemplate.freeTemplates.length, 8);
      expect(TetTemplate.vipTemplates.length, 30);

      expect(TetTemplate.byCategory(TetTemplateCategory.basic).length, 8);
      expect(TetTemplate.byCategory(TetTemplateCategory.formal).length, 10);
      expect(TetTemplate.byCategory(TetTemplateCategory.witty).length, 10);
      expect(TetTemplate.byCategory(TetTemplateCategory.youthTrend).length, 10);

      // Bảo toàn 8 ID nền cũ để tương thích thiệp đã lưu.
      const legacyIds = [
        'red_royal',
        'mai_vang',
        'dao_hong',
        'lantern_night',
        'fireworks_2027',
        'cream_minimal',
        'emerald_jade',
        'gold_fortune',
      ];
      for (final id in legacyIds) {
        final tpl = TetTemplate.byId(id);
        expect(tpl.id, id);
        expect(tpl.isVip, isFalse);
      }
    });

    test('all template IDs are unique and every VIP asset file exists', () {
      final ids = TetTemplate.builtIns.map((t) => t.id).toSet();
      expect(ids.length, TetTemplate.builtIns.length);

      for (final tpl in TetTemplate.vipTemplates) {
        expect(tpl.isVip, isTrue);
        expect(tpl.isIllustrated, isTrue);
        expect(tpl.suggestedTitle, isNotNull);
        expect(tpl.suggestedWish, isNotNull);
        expect(
          File(tpl.imageAsset!).existsSync(),
          isTrue,
          reason: 'Thiếu file asset: ${tpl.imageAsset}',
        );
      }
    });

    test('magicShuffle respects Free vs VIP pool', () {
      final controller = CanvasEditorController();
      for (var i = 0; i < 20; i++) {
        controller.magicShuffle(includeVip: false);
        final active = TetTemplate.byId(controller.state.templateId);
        expect(active.isVip, isFalse);
      }
    });
  });
}
