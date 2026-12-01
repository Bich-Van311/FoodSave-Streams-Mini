import 'package:flutter/material.dart';

import 'core/theme/app_colors.dart';
import 'data/models/food_model.dart';
import 'data/repositories/food_stream_repository.dart';

void main() => runApp(const FoodSaveStreamsApp());

class FoodSaveStreamsApp extends StatefulWidget {
  const FoodSaveStreamsApp({super.key});

  @override
  State<FoodSaveStreamsApp> createState() => _FoodSaveStreamsAppState();
}

class _FoodSaveStreamsAppState extends State<FoodSaveStreamsApp> {
  late final FoodStreamRepository repository;

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    FoodModel sample(String id, String name, double amount, String unit, int days) =>
        FoodModel(
          id: id,
          name: name,
          quantity: amount,
          unit: unit,
          category: 'Thực phẩm',
          daysUntilExpiry: days,
          expiryDate: today.add(Duration(days: days)),
        );
    repository = FoodStreamRepository(initialFoods: [
      sample('milk', 'Sữa tươi', 1, 'hộp', 5),
      sample('tomato', 'Cà chua', 4, 'quả', 2),
      sample('yogurt', 'Sữa chua', 4, 'hũ', 1),
      sample('egg', 'Trứng gà', 6, 'quả', 12),
    ]);
  }

  @override
  void dispose() {
    repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'FoodSave Streams Demo',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
          scaffoldBackgroundColor: AppColors.background,
        ),
        home: DemoPage(repository: repository),
      );
}

class DemoPage extends StatefulWidget {
  const DemoPage({required this.repository, super.key});
  final FoodStreamRepository repository;

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  FoodStreamRepository get repository => widget.repository;
  late final _summaryStream = repository.watchFoods();
  late final _listStream = repository.watchFoods();
  String _query = '';
  StorageLocation? _location;
  ExpiryStatus? _status;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          leading: const Icon(Icons.kitchen_outlined, color: AppColors.primary),
          title: const Text('Tủ lạnh nhà mình',
              style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
              tooltip: 'Thêm thực phẩm',
              onPressed: () => _addFood(context),
              icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const Text('Thực phẩm của nhà mình',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('Sửa một món để xem nhiều phần giao diện cùng nhận dữ liệu mới.',
                    style: TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: 14),
                const _HintCard(),
                const SizedBox(height: 14),
                TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Tìm thực phẩm',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
                const SizedBox(height: 8),
                _FilterRow(
                  children: [
                    for (final location in <StorageLocation?>[null, ..._fridgeLocations])
                      ChoiceChip(
                        label: Text(location == null ? 'Tất cả' : _storageLabel(location)),
                        showCheckmark: false,
                        selected: _location == location,
                        onSelected: (selected) =>
                            setState(() => _location = selected ? location : null),
                      ),
                  ],
                ),
                _Summary(
                  stream: _summaryStream,
                  initialFoods: repository.currentFoods,
                  selected: _status,
                  onSelect: (status) => setState(() => _status = status),
                ),
                const SizedBox(height: 18),
                const Text('Danh sách thực phẩm',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                _FoodList(
                  repository: repository,
                  stream: _listStream,
                  query: _query,
                  location: _location,
                  status: _status,
                ),
                const SizedBox(height: 12),
                const Text('Dữ liệu demo ở trong bộ nhớ; mở lại app sẽ nạp dữ liệu mẫu.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
        ),
      );

  Future<void> _addFood(BuildContext context) async {
    final food = await _foodForm(context);
    if (food == null || !context.mounted) return;
    await repository.addFood(food);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã thêm ${food.name} vào danh sách')),
      );
    }
  }
}

const _fridgeLocations = [StorageLocation.fridge, StorageLocation.freezer];

String _storageLabel(StorageLocation location) => switch (location) {
  StorageLocation.fridge => 'Ngăn mát',
  StorageLocation.freezer => 'Ngăn đông',
  StorageLocation.pantry => 'Tủ khô',
};

Future<FoodModel?> _foodForm(BuildContext context, {FoodModel? food}) {
  final key = GlobalKey<FormState>();
  final today = DateUtils.dateOnly(DateTime.now());
  var expiry = food?.expiryDate ??
      DateTime(today.year, today.month, today.day + (food?.daysUntilExpiry ?? 3));
  var storage = food?.storageLocation ?? StorageLocation.fridge;
  late String name;
  late double quantity;
  late String unit;

  String? requiredText(String? value) =>
      (value ?? '').trim().isEmpty ? 'Vui lòng nhập thông tin' : null;
  double? parseQuantity(String? value) =>
      double.tryParse((value ?? '').trim().replaceAll(',', '.'));

  return showDialog<FoodModel>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(food == null ? 'Thêm thực phẩm' : 'Chỉnh sửa thực phẩm'),
        scrollable: true,
        content: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: food?.name,
                decoration: const InputDecoration(labelText: 'Tên thực phẩm'),
                textInputAction: TextInputAction.next,
                validator: requiredText,
                onSaved: (value) => name = value!.trim(),
              ),
              TextFormField(
                initialValue: food?.quantity.toString() ?? '1',
                decoration: const InputDecoration(labelText: 'Số lượng'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  final number = parseQuantity(value);
                  return number == null || !number.isFinite || number <= 0
                      ? 'Nhập số lượng lớn hơn 0'
                      : null;
                },
                onSaved: (value) => quantity = parseQuantity(value)!,
              ),
              TextFormField(
                initialValue: food?.unit,
                decoration: const InputDecoration(labelText: 'Đơn vị'),
                validator: requiredText,
                onSaved: (value) => unit = value!.trim(),
              ),
              DropdownButtonFormField<StorageLocation>(
                initialValue: storage,
                decoration: const InputDecoration(labelText: 'Khu vực lưu trữ'),
                items: [
                  for (final location in _fridgeLocations)
                    DropdownMenuItem(
                      value: location,
                      child: Text(_storageLabel(location)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => storage = value);
                },
              ),
              TextButton.icon(
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(
                  'Hết hạn: ${expiry.day}/${expiry.month}/${expiry.year}',
                ),
                onPressed: () async {
                  FocusScope.of(context).unfocus();
                  final chosen = await showDatePicker(
                    context: context,
                    initialDate: expiry,
                    firstDate: DateTime(1900),
                    lastDate: DateTime(2200, 12, 31),
                    helpText: 'Chọn ngày hết hạn',
                    cancelText: 'Hủy',
                    confirmText: 'Chọn',
                  );
                  if (chosen != null && context.mounted) {
                    setDialogState(() => expiry = chosen);
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              final form = key.currentState!;
              if (!form.validate()) return;
              form.save();

              final days = DateTime.utc(expiry.year, expiry.month, expiry.day)
                  .difference(DateTime.utc(today.year, today.month, today.day))
                  .inDays;
              final result = food?.copyWith(
                    name: name,
                    quantity: quantity,
                    unit: unit,
                    expiryDate: expiry,
                    daysUntilExpiry: days,
                    storageLocation: storage,
                  ) ??
                  FoodModel(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    name: name,
                    quantity: quantity,
                    unit: unit,
                    category: 'Thực phẩm',
                    expiryDate: expiry,
                    daysUntilExpiry: days,
                    storageLocation: storage,
                  );
              Navigator.of(context).pop(result);
            },
            child: Text(food == null ? 'Thêm' : 'Lưu'),
          ),
        ],
      ),
    ),
  );
}

class _HintCard extends StatelessWidget {
  const _HintCard();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.primaryContainer),
        ),
        child: const Text(
          'Thử: chọn Sữa tươi → chọn ngày mai làm ngày hết hạn → xem danh sách và thống kê cập nhật cùng lúc.',
          style: TextStyle(height: 1.45),
        ),
      );
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(spacing: 6, children: children),
      );
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.stream,
    required this.initialFoods,
    required this.selected,
    required this.onSelect,
  });

  final Stream<List<FoodModel>> stream;
  final List<FoodModel> initialFoods;
  final ExpiryStatus? selected;
  final ValueChanged<ExpiryStatus?> onSelect;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FoodModel>>(
        stream: stream,
        initialData: initialFoods,
        builder: (context, snapshot) {
          final foods = snapshot.data ?? initialFoods;
          const options = <(ExpiryStatus?, String)>[
            (null, 'Trong tủ'),
            (ExpiryStatus.fresh, 'Còn hạn'),
            (ExpiryStatus.expiringSoon, 'Sắp hết hạn'),
            (ExpiryStatus.expired, 'Đã hết hạn'),
          ];
          return _FilterRow(
            children: [
              for (final (status, label) in options)
                ChoiceChip(
                  label: Text(
                    '$label · ${status == null ? foods.length : foods.where((food) => food.expiryStatus == status).length}',
                  ),
                  showCheckmark: false,
                  selected: selected == status,
                  onSelected: (active) => onSelect(active ? status : null),
                ),
            ],
          );
        },
      );
}

class _FoodList extends StatelessWidget {
  const _FoodList({
    required this.repository,
    required this.stream,
    required this.query,
    required this.location,
    required this.status,
  });

  final FoodStreamRepository repository;
  final Stream<List<FoodModel>> stream;
  final String query;
  final StorageLocation? location;
  final ExpiryStatus? status;

  @override
  Widget build(BuildContext context) => StreamBuilder<List<FoodModel>>(
        stream: stream,
        initialData: repository.currentFoods,
        builder: (context, snapshot) {
          final foods = (snapshot.data ?? repository.currentFoods).where((food) {
            return food.name.toLowerCase().contains(query) &&
                (location == null || food.storageLocation == location) &&
                (status == null || food.expiryStatus == status);
          }).toList();
          if (foods.isEmpty) {
            return const Text('Không có thực phẩm phù hợp.');
          }
          final shownLocations = _fridgeLocations.where(
            (location) => foods.any((food) => food.storageLocation == location),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final location in shownLocations) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    _storageLabel(location),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                for (final food in foods.where(
                  (food) => food.storageLocation == location,
                ))
                  Card(
                    color: AppColors.surface,
                    child: ListTile(
                      leading: const Icon(Icons.fastfood_outlined),
                      title: Text(food.name),
                      subtitle: Text(
                        '${food.quantity} ${food.unit} • ${food.expiryLabel}',
                        style: TextStyle(color: _statusColor(food.expiryStatus)),
                      ),
                      onTap: () async {
                        final updated = await _foodForm(context, food: food);
                        if (updated != null && context.mounted) {
                          await repository.updateFood(updated);
                        }
                      },
                      trailing: IconButton(
                        tooltip: 'Xóa ${food.name}',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _deleteFood(context, food),
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      );

  Future<void> _deleteFood(BuildContext context, FoodModel food) async {
    await repository.deleteFood(food.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã xóa ' + food.name)),
      );
    }
  }
}

Color _statusColor(ExpiryStatus status) => switch (status) {
      ExpiryStatus.expired => AppColors.danger,
      ExpiryStatus.expiringSoon => AppColors.accentOrange,
      ExpiryStatus.fresh => AppColors.accentGreen,
    };

