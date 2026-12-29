import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database.dart';

final _database = AppDatabase();

final databaseProvider = Provider<AppDatabase>((ref) => _database);