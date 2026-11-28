// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../config/app_config.dart';
import '../format/number_format.dart';

/// A person's details as the API's users rules keep them (users.RefusalOfDetails, refusalOfNew, KeepsPolicy and RefusalOfEmail; UC-007, redix-api #107 R2), so a form
/// refuses before it sends what the API would refuse, the API staying the second layer. Each answers the API's code, empty when nothing refuses, and none refuses what
/// the API would take.

final _mobile = RegExp(r'^\+?[0-9]*$');
final _email = RegExp(r'^[^@\s]+@[^@\s]+$');
final _letter = RegExp(r'\p{L}', unicode: true);
final _digit = RegExp(r'\p{Nd}', unicode: true);

/// invalidName when [displayName], once trimmed, is empty or longer than a person's name may be; invalidMobile when [mobile] is not [isAcceptableMobile].
String refusalOfDetails(String displayName, String mobile) {
  if (displayName.trim().isEmpty || config.isTooLong(displayName, Limit.personName)) {
    return 'invalidName';
  }
  return isAcceptableMobile(mobile) ? '' : 'invalidMobile';
}

/// Whether [mobile] may be kept for a person or a supplier, as the API's users.IsAcceptableMobile takes it: in Western digits once trimmed, empty, or digits after one
/// leading plus, no longer than a mobile may be.
bool isAcceptableMobile(String mobile) {
  final typed = westernDigits(mobile).trim();
  return _mobile.hasMatch(typed) && !config.isTooLong(typed, Limit.mobile);
}

/// emailInvalid when [email], once trimmed, cannot be an address: empty, with no single @ between a name and a domain, a space in it, or longer than an email may be.
/// Every person keeps one (redix-api #127, AC-55.1).
String refusalOfEmail(String email) {
  final typed = email.trim();
  return _email.hasMatch(typed) && !config.isTooLong(typed, Limit.email) ? '' : 'emailInvalid';
}

/// Whether [password] keeps the password policy: at least the API's passwordMinimumLength characters, a letter and a digit, and not [username] whatever its case
/// (UC-003, redix-api #97 D1).
bool keepsPasswordPolicy(String password, String username) =>
    !config.isTooShortForAPassword(password) && _letter.hasMatch(password) && _digit.hasMatch(password) && password.toLowerCase() != username.trim().toLowerCase();

/// Why a new person cannot be made, in the API's order: invalidUsername when [username], once trimmed, is empty or longer than a username may be; weakPassword when
/// [password] does not keep the policy; then [refusalOfDetails].
String refusalOfNewPerson(String displayName, String username, String mobile, String password) {
  if (username.trim().isEmpty || config.isTooLong(username, Limit.username)) {
    return 'invalidUsername';
  }
  return keepsPasswordPolicy(password, username) ? refusalOfDetails(displayName, mobile) : 'weakPassword';
}

/// invalidRoleName when [roleName], once trimmed, is longer than a role name may be (the owner, 9 Nov 2026); an empty one is no role name.
String refusalOfRoleName(String roleName) => config.isTooLong(roleName, Limit.roleName) ? 'invalidRoleName' : '';
