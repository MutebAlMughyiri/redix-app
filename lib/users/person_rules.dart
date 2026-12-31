// Copyright 2026 Tech Details. All rights reserved.
// Use of this file is governed by the LICENSE file at the root of this repository.

import '../config/app_config.dart';
import '../config/limit.dart';
import '../format/number_format.dart';

/// A person's details as the API's users rules keep them (users.refusalOfDetails, IsMobile and IsEmail; UC-007, redix-api #107 R2), so a form refuses before it sends
/// what the API would refuse, the API staying the second layer. Each refusal answers the API's code, empty when nothing refuses, and none refuses what the API would take.

final _mobile = RegExp(r'^(\+?[0-9]+)?$');
final _email = RegExp(r'^[^@\s]+@[^@\s]+$');

/// invalidName when [displayName], once trimmed, is longer than a person's name may be, an empty one being their email (redix-api #190 D12); invalidMobile when [mobile] is not [isAcceptableMobile].
String refusalOfDetails(String displayName, String mobile) {
  if (config.isTooLong(displayName, Limit.personName)) {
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

/// [login] as it is sent to sign in with: an email or a mobile, trimmed, its digits Western however they were typed (redix-api #190 R16).
String loginAsSent(String login) => westernDigits(login).trim();

/// Whether [login] may sign in: an email or a mobile number (redix-api #190 R16).
bool isLogin(String login) => isMobile(login) || refusalOfEmail(loginAsSent(login)).isEmpty;

/// Whether [login] is a mobile number rather than an email, as the API's users.IsMobile says.
bool isMobile(String login) => loginAsSent(login).isNotEmpty && isAcceptableMobile(login);

/// [email] as it shows beside [displayName]: empty while it stands for the name (redix-api #190 D12).
String emailBeside(String displayName, String email) => displayName == email ? '' : email;

/// invalidRoleName when [roleName], once trimmed, is longer than a role name may be (the owner, 9 Nov 2026); an empty one is no role name.
String refusalOfRoleName(String roleName) => config.isTooLong(roleName, Limit.roleName) ? 'invalidRoleName' : '';
