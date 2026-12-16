import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../widgets/result_wheel_card.dart';

class HistoryEntry {
  final String modeLabel;
  final String value;
  final String time;

  HistoryEntry({
    required this.modeLabel,
    required this.value,
    required this.time,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Random _random = Random();
  int _tabIndex = 0;
  bool _isSpinning = false;

  // 1. Число
  final TextEditingController _minCtrl = TextEditingController(text: '1');
  final TextEditingController _maxCtrl = TextEditingController(text: '100');
  bool _noRepeatNumbers = false;
  final Set<int> _usedNumbers = {};

  // 2. Монетка и кубик
  int _diceSides = 6;

  // 3. Список / Жребий
  final TextEditingController _itemCtrl = TextEditingController();
  final List<String> _items = [
    'Пицца',
    'Бургер',
    'Суши',
    'Шаурма',
    'Паста',
  ];
  bool _removeWinner = false;

  String _resultTitle = 'Готов к запуску';
  String _resultSubtitle = 'Выбери режим и нажми кнопку ниже';
  final List<HistoryEntry> _history = [];

  @override
  void dispose() {
    _minCtrl.dispose();
    _maxCtrl.dispose();
    _itemCtrl.dispose();
    super.dispose();
  }

  String _nowFormatted() {
    final now = DateTime.now();
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    final s = now.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  void _addHistory(String mode, String value) {
    _history.insert(
      0,
      HistoryEntry(modeLabel: mode, value: value, time: _nowFormatted()),
    );
    if (_history.length > 15) {
      _history.removeLast();
    }
  }

  Future<void> _runWithAnimation({
    required List<String> previewFrames,
    required String Function() computeFinal,
    required String modeName,
    String Function(String finalVal)? subtitleBuilder,
    void Function(String finalVal)? onComplete,
  }) async {
    if (_isSpinning) return;
    HapticFeedback.lightImpact();

    setState(() {
      _isSpinning = true;
    });

    for (int i = 0; i < 7; i++) {
      await Future.delayed(const Duration(milliseconds: 45));
      if (!mounted) return;
      setState(() {
        _resultTitle = previewFrames[_random.nextInt(previewFrames.length)];
        _resultSubtitle = 'Выбираем...';
      });
    }

    final finalVal = computeFinal();
    HapticFeedback.mediumImpact();

    if (!mounted) return;
    setState(() {
      _isSpinning = false;
      _resultTitle = finalVal;
      _resultSubtitle = subtitleBuilder != null
          ? subtitleBuilder(finalVal)
          : 'Результат зафиксирован в ${_nowFormatted()}';
      _addHistory(modeName, finalVal);
      onComplete?.call(finalVal);
    });
  }

  void _triggerGeneration() {
    if (_tabIndex == 0) {
      _generateNumber();
    } else if (_tabIndex == 1) {
      _flipCoin();
    } else if (_tabIndex == 2) {
      _rollDice();
    } else {
      _pickFromList();
    }
  }

  void _generateNumber() {
    final minVal = int.tryParse(_minCtrl.text.trim());
    final maxVal = int.tryParse(_maxCtrl.text.trim());

    if (minVal == null || maxVal == null) {
      setState(() {
        _resultTitle = 'Ошибка ввода';
        _resultSubtitle = 'Укажи целые числа в полях «От» и «До»';
      });
      return;
    }
    if (minVal > maxVal) {
      setState(() {
        _resultTitle = 'Неверный диапазон';
        _resultSubtitle = 'Значение «От» не должно быть больше «До»';
      });
      return;
    }

    final totalCount = maxVal - minVal + 1;
    if (_noRepeatNumbers && _usedNumbers.length >= totalCount) {
      setState(() {
        _resultTitle = 'Числа закончились';
        _resultSubtitle = 'Нажми «Сбросить историю чисел», чтобы начать заново';
      });
      return;
    }

    final frames = List.generate(
      6,
      (_) => (minVal + _random.nextInt(totalCount)).toString(),
    );

    _runWithAnimation(
      previewFrames: frames,
      modeName: 'Число ($minVal–$maxVal)',
      computeFinal: () {
        int candidate;
        do {
          candidate = minVal + _random.nextInt(totalCount);
        } while (_noRepeatNumbers && _usedNumbers.contains(candidate));

        if (_noRepeatNumbers) {
          _usedNumbers.add(candidate);
        }
        return candidate.toString();
      },
      subtitleBuilder: (_) => _noRepeatNumbers
          ? 'Использовано ${_usedNumbers.length} из $totalCount'
          : 'Диапазон от $minVal до $maxVal',
    );
  }

  void _flipCoin() {
    _runWithAnimation(
      previewFrames: const ['ОРЁЛ', 'РЕШКА'],
      modeName: 'Монетка',
      computeFinal: () => _random.nextBool() ? 'ОРЁЛ' : 'РЕШКА',
      subtitleBuilder: (_) => 'Честный бросок 50 / 50',
    );
  }

  void _rollDice() {
    final frames = List.generate(6, (_) => '${1 + _random.nextInt(_diceSides)}');
    _runWithAnimation(
      previewFrames: frames,
      modeName: 'Кубик D$_diceSides',
      computeFinal: () => '${1 + _random.nextInt(_diceSides)}',
      subtitleBuilder: (_) => 'Грань кубика D$_diceSides',
    );
  }

  void _pickFromList() {
    if (_items.isEmpty) {
      setState(() {
        _resultTitle = 'Список пуст';
        _resultSubtitle = 'Добавь хотя бы один вариант выше';
      });
      return;
    }

    _runWithAnimation(
      previewFrames: _items,
      modeName: 'Жребий',
      computeFinal: () => _items[_random.nextInt(_items.length)],
      subtitleBuilder: (_) => _removeWinner
          ? 'Победитель убран из списка'
          : 'Выбрано из ${_items.length} вариантов',
      onComplete: (winner) {
        if (_removeWinner) {
          _items.remove(winner);
        }
      },
    );
  }

  void _addItem() {
    final text = _itemCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _items.add(text);
      _itemCtrl.clear();
    });
  }

  IconData _currentIcon() {
    switch (_tabIndex) {
      case 0:
        return Icons.tag_rounded;
      case 1:
        return Icons.monetization_on_rounded;
      case 2:
        return Icons.casino_rounded;
      default:
        return Icons.format_list_bulleted_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'RANDOMIZER',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
            fontSize: 17,
            color: Color(0xFFFFC837),
          ),
        ),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              tooltip: 'История бросков',
              icon: Badge(
                label: Text('${_history.length}'),
                child: const Icon(Icons.history_rounded),
              ),
              onPressed: _showHistorySheet,
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0B0F1E),
              Color(0xFF141B34),
              Color(0xFF0B0F1E),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ResultWheelCard(
                      title: _resultTitle,
                      subtitle: _resultSubtitle,
                      isSpinning: _isSpinning,
                      icon: _currentIcon(),
                    ),
                    const SizedBox(height: 20),

                    // Панель настроек активной вкладки
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF161C33),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                      child: _buildTabControls(),
                    ),
                    const SizedBox(height: 20),

                    // Кнопка запуска
                    SizedBox(
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed: _isSpinning ? null : _triggerGeneration,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFC837),
                          foregroundColor: const Color(0xFF0F1324),
                          disabledBackgroundColor:
                              const Color(0xFFFFC837).withValues(alpha: 0.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        icon: const Icon(Icons.bolt_rounded, size: 24),
                        label: Text(
                          _isSpinning ? 'Крутим...' : 'Сгенерировать',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF11162B),
        indicatorColor: const Color(0xFFFFC837).withValues(alpha: 0.22),
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          setState(() {
            _tabIndex = idx;
            _resultTitle = 'Готов к запуску';
            _resultSubtitle = 'Нажми кнопку ниже';
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.tag_outlined),
            selectedIcon: Icon(Icons.tag, color: Color(0xFFFFC837)),
            label: 'Число',
          ),
          NavigationDestination(
            icon: Icon(Icons.monetization_on_outlined),
            selectedIcon: Icon(Icons.monetization_on, color: Color(0xFFFFC837)),
            label: 'Монетка',
          ),
          NavigationDestination(
            icon: Icon(Icons.casino_outlined),
            selectedIcon: Icon(Icons.casino, color: Color(0xFFFFC837)),
            label: 'Кубик',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt, color: Color(0xFFFFC837)),
            label: 'Список',
          ),
        ],
      ),
    );
  }

  Widget _buildTabControls() {
    switch (_tabIndex) {
      case 0:
        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'От',
                      filled: true,
                      fillColor: const Color(0xFF0E1326),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _maxCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'До',
                      filled: true,
                      fillColor: const Color(0xFF0E1326),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Без повторений',
                style: TextStyle(fontSize: 14),
              ),
              subtitle: const Text(
                'Исключать уже выпавшие числа',
                style: TextStyle(fontSize: 12, color: Colors.white54),
              ),
              value: _noRepeatNumbers,
              activeColor: const Color(0xFFFFC837),
              onChanged: (val) {
                setState(() {
                  _noRepeatNumbers = val;
                  _usedNumbers.clear();
                });
              },
            ),
            if (_noRepeatNumbers && _usedNumbers.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _usedNumbers.clear();
                      _resultSubtitle = 'Счётчик сброшен';
                    });
                  },
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Сбросить выпавшие'),
                ),
              ),
          ],
        );

      case 1:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline, size: 18, color: Colors.white54),
              SizedBox(width: 8),
              Text(
                'Классический бросок: Орёл или Решка',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Количество граней кубика:',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [4, 6, 8, 10, 12, 20].map((sides) {
                final selected = _diceSides == sides;
                return ChoiceChip(
                  label: Text('D$sides'),
                  selected: selected,
                  selectedColor: const Color(0xFFFFC837),
                  labelStyle: TextStyle(
                    color: selected ? const Color(0xFF0F1324) : Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _diceSides = sides;
                    });
                  },
                );
              }).toList(),
            ),
          ],
        );

      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _itemCtrl,
                    onSubmitted: (_) => _addItem(),
                    decoration: InputDecoration(
                      hintText: 'Добавить вариант...',
                      filled: true,
                      fillColor: const Color(0xFF0E1326),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addItem,
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC837),
                    foregroundColor: const Color(0xFF0F1324),
                  ),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _items.asMap().entries.map((entry) {
                return InputChip(
                  label: Text(entry.value),
                  backgroundColor: const Color(0xFF0E1326),
                  onDeleted: () {
                    setState(() {
                      _items.removeAt(entry.key);
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Убирать победителя',
                style: TextStyle(fontSize: 14),
              ),
              value: _removeWinner,
              activeColor: const Color(0xFFFFC837),
              onChanged: (val) => setState(() => _removeWinner = val),
            ),
          ],
        );
    }
  }

  void _showHistorySheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF161C33),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'История генераций',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _history.clear());
                      Navigator.pop(ctx);
                    },
                    child: const Text(
                      'Очистить всё',
                      style: TextStyle(color: Color(0xFFFFC837)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _history.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final item = _history[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        item.value,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFC837),
                        ),
                      ),
                      subtitle: Text(item.modeLabel),
                      trailing: Text(
                        item.time,
                        style: const TextStyle(color: Colors.white54),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
