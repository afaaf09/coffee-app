import 'package:flutter_test/flutter_test.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/app_user.dart';
import 'package:itcs444_coffee_app/auth_profiles/models/branch.dart';
import 'package:itcs444_coffee_app/auth_profiles/validators.dart';

void main() {
  test('validators', () {
    expect(Validators.email('a@b.com'), isNull);
    expect(Validators.email('not-an-email'), isNotNull);
    expect(Validators.password('abc12'), isNotNull);
    expect(Validators.password('abcdef'), isNotNull);
    expect(Validators.password('abc123'), isNull);
    expect(Validators.phone(''), isNull);
    expect(Validators.phone('3312 3456'), isNull);
    expect(Validators.phone('123'), isNotNull);
    expect(Validators.price('1.250'), isNull);
    expect(Validators.price('0'), isNotNull);
  });

  test('branch average ignores missing prices and round-trips', () {
    final b = Branch(id: 'x', ownerId: 'o', espressoPrice: 1.2, spanishLattePrice: 1.8);
    expect(b.avgDrinkPrice, closeTo(1.5, 1e-9));
    final back = Branch.fromMap('x', b.toMap());
    expect(back.isActive, isTrue);
    expect(back.spanishLattePrice, 1.8);
    expect(Branch(id: '', ownerId: 'o').completion, 0);
  });

  test('user copyWith keeps id, role and email', () {
    final u = AppUser(id: '1', role: 'customer', email: 'a@b.com', name: 'A');
    final c = u.copyWith(name: 'B', preferredRoast: 'dark');
    expect([c.id, c.role, c.email, c.name, c.preferredRoast], ['1', 'customer', 'a@b.com', 'B', 'dark']);
  });
}
