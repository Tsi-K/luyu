import 'package:flutter_test/flutter_test.dart';
import 'package:lvyu/core/account.dart';

class _MemoryStore implements AccountStore {
  LocalAccount? saved;
  int writes = 0;

  @override
  Future<LocalAccount?> read() async => saved;

  @override
  Future<void> write(LocalAccount account) async {
    saved = account;
    writes++;
  }

  @override
  Future<void> clear() async {
    saved = null;
  }
}

void main() {
  test('第一次使用：没有档案，保存后能读回', () async {
    final _MemoryStore store = _MemoryStore();
    final AccountController controller = AccountController(store: store);
    await controller.load();
    expect(controller.hasAccount, isFalse);

    await controller.save(name: ' 阿明 ', city: '槟城', level: 'A2');
    expect(controller.hasAccount, isTrue);
    expect(controller.account?.name, '阿明');
    expect(controller.account?.city, '槟城');
    expect(store.writes, 1);

    final AccountController reloaded = AccountController(store: store);
    await reloaded.load();
    expect(reloaded.account?.level, 'A2');
  });

  test('空名字不覆盖已有档案', () async {
    final AccountController controller =
        AccountController(store: _MemoryStore());
    await controller.save(name: '阿明', city: '新山', level: 'A1');
    await controller.save(name: '   ', city: '吉隆坡', level: 'A0');
    expect(controller.account?.name, '阿明');
  });

  test('清空档案后回到未创建状态', () async {
    final AccountController controller =
        AccountController(store: _MemoryStore());
    await controller.save(name: '阿明', city: '吉隆坡', level: 'A1');
    await controller.clear();
    expect(controller.hasAccount, isFalse);
  });

  test('档案保存岗位，更新时省略岗位会保留旧值', () async {
    final AccountController controller =
        AccountController(store: _MemoryStore());
    await controller.save(
      name: '阿明',
      city: '吉隆坡',
      level: 'A1',
      roleId: 'frontdesk',
    );
    expect(controller.account?.roleId, 'frontdesk');

    await controller.save(name: '阿明', city: '槟城', level: 'A2');
    expect(controller.account?.roleId, 'frontdesk');
    expect(controller.account?.city, '槟城');

    await controller.save(
      name: '阿明',
      city: '槟城',
      level: 'A2',
      roleId: 'retail',
    );
    expect(controller.account?.roleId, 'retail');
  });
}
