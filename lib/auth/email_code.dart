// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../config/app_config.dart';
import '../format/number_format.dart';
import '../words/word_getters.g.dart';

/// A code an email carried, as the API compares it: in Western digits once trimmed, however it was typed (redix-api #107 R6).
String codeAsSent(String typed) => westernDigits(typed).trim();

/// signIn.codeWrong when [code], as [codeAsSent] gives it, cannot be one the API's emails carry, so it spends none of the tries the API counts (redix-api #107 R2); empty
/// when it may be.
String refusalOfCode(String code) => config.isCodeShaped(code) ? '' : WordKey.signInCodeWrong;
