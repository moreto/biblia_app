import 'package:app/data/model/menu/menu_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('menu nulo (nenhum item liberado aos perfis do usuário) vira lista vazia', () {
    expect(MenuModel.fromJson({'menu': null}).menu, isEmpty);
    expect(MenuModel.fromJson({}).menu, isEmpty);
  });

  test('lê as raízes com os filhos', () {
    final model = MenuModel.fromJson({
      'menu': [
        {
          'menuId': 1,
          'menuNome': 'App',
          'menuChave': 'app',
          'menuIcone': 'apps',
          'menuSequencia': 1,
          'children': [
            {
              'menuId': 2,
              'menuNome': 'Configurações',
              'menuChave': 'configuracoes',
              'menuIcone': 'cog-outline',
              'menuSequencia': 1,
              'menuRota': '/configuracoes',
            },
          ],
        },
      ],
    });
    expect(model.menu.single.menuChave, 'app');
    expect(model.menu.single.children!.single.menuRota, '/configuracoes');
  });
}
