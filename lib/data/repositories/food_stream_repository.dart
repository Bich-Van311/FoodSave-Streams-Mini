import 'dart:async';

import '../models/food_model.dart';

/// Adaptation of FoodSave's in-memory repository for the Streams demo.
class FoodStreamRepository {
  FoodStreamRepository({required List<FoodModel> initialFoods})
      : _foods = List<FoodModel>.of(initialFoods);

  final List<FoodModel> _foods;
  final StreamController<List<FoodModel>> _controller =
      StreamController<List<FoodModel>>.broadcast();

  List<FoodModel> get currentFoods => List.unmodifiable(_foods);

  /// New listeners receive the current snapshot, then all future changes.
  Stream<List<FoodModel>> watchFoods() async* {
    yield currentFoods;
    yield* _controller.stream;
  }

  Future<void> addFood(FoodModel food) async {
    _validate(food);
    if (_foods.any((item) => item.id == food.id)) {
      throw StateError('Thực phẩm đã tồn tại: ' + food.id);
    }
    _foods.add(food);
    _publish();
  }

  Future<void> updateFood(FoodModel food) async {
    _validate(food);
    final index = _foods.indexWhere((item) => item.id == food.id);
    if (index < 0) throw StateError('Không tìm thấy: ' + food.id);
    _foods[index] = food;
    _publish();
  }

  Future<void> deleteFood(String id) async {
    final index = _foods.indexWhere((item) => item.id == id);
    if (index < 0) throw StateError('Không tìm thấy: ' + id);
    _foods.removeAt(index);
    _publish();
  }

  void _publish() => _controller.sink.add(currentFoods);

  void _validate(FoodModel food) {
    if (food.id.trim().isEmpty) throw ArgumentError('ID không được để trống');
    if (food.name.trim().isEmpty) throw ArgumentError('Tên món không được để trống');
    if (!food.quantity.isFinite || food.quantity <= 0) {
      throw ArgumentError('Số lượng phải lớn hơn 0');
    }
    if (food.unit.trim().isEmpty) throw ArgumentError('Đơn vị không được để trống');
  }

  Future<void> dispose() => _controller.close();
}
