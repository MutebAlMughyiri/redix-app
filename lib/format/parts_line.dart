// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

/// The non-empty [parts] of a line, joined by a middle dot, the one way a row writes its details (deep review, 9 Nov 2026).
String partsLine(Iterable<String> parts) => parts.where((part) => part.isNotEmpty).join(' · ');

/// [label] and the [value] it names, «الحالة: معتمد», the one way a line says what it shows (findings row 640).
String labelled(String label, String value) => '$label: $value';

/// [label] with how many it counts, «المصروفات المعلقة (3)» (findings row 640).
String counted(String label, int count) => '$label ($count)';
