// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../config/app_config.dart';
import '../config/limit.dart';

/// Whether [typed] may name something of a project - the project, a unit, a table, an account - as the API's naming rule takes it (naming.Named, redix-api #107 R2):
/// one character at least once trimmed, and no longer than the API's nameMaxLength.
bool isNamed(String typed) => typed.trim().isNotEmpty && !config.isTooLong(typed, Limit.name);
