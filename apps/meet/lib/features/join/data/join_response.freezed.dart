// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'join_response.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$JoinResponse {

 JoinedMeeting get meeting; JoinedParticipant get participant; RtcAccess get rtc;/// Secret for `POST /api/meetings/token`, valid on the same server only.
 String get rejoinKey;
/// Create a copy of JoinResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$JoinResponseCopyWith<JoinResponse> get copyWith => _$JoinResponseCopyWithImpl<JoinResponse>(this as JoinResponse, _$identity);

  /// Serializes this JoinResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as JoinResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is JoinResponse&&(identical(other.meeting, _this.meeting) || other.meeting == _this.meeting)&&(identical(other.participant, _this.participant) || other.participant == _this.participant)&&(identical(other.rtc, _this.rtc) || other.rtc == _this.rtc)&&(identical(other.rejoinKey, _this.rejoinKey) || other.rejoinKey == _this.rejoinKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as JoinResponse;
  return Object.hash(runtimeType,_this.meeting,_this.participant,_this.rtc,_this.rejoinKey);
}



}

/// @nodoc
abstract mixin class $JoinResponseCopyWith<$Res>  {
  factory $JoinResponseCopyWith(JoinResponse value, $Res Function(JoinResponse) _then) = _$JoinResponseCopyWithImpl;
@useResult
$Res call({
 JoinedMeeting meeting, JoinedParticipant participant, RtcAccess rtc, String rejoinKey
});


$JoinedMeetingCopyWith<$Res> get meeting;$JoinedParticipantCopyWith<$Res> get participant;$RtcAccessCopyWith<$Res> get rtc;

}
/// @nodoc
class _$JoinResponseCopyWithImpl<$Res>
    implements $JoinResponseCopyWith<$Res> {
  _$JoinResponseCopyWithImpl(this._self, this._then);

  final JoinResponse _self;
  final $Res Function(JoinResponse) _then;

/// Create a copy of JoinResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? meeting = null,Object? participant = null,Object? rtc = null,Object? rejoinKey = null,}) {
  return _then(JoinResponse(
meeting: null == meeting ? _self.meeting : meeting // ignore: cast_nullable_to_non_nullable
as JoinedMeeting,participant: null == participant ? _self.participant : participant // ignore: cast_nullable_to_non_nullable
as JoinedParticipant,rtc: null == rtc ? _self.rtc : rtc // ignore: cast_nullable_to_non_nullable
as RtcAccess,rejoinKey: null == rejoinKey ? _self.rejoinKey : rejoinKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of JoinResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$JoinedMeetingCopyWith<$Res> get meeting {
  
  return $JoinedMeetingCopyWith<$Res>(_self.meeting, (value) {
    return _then(_self.copyWith(meeting: value));
  });
}/// Create a copy of JoinResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$JoinedParticipantCopyWith<$Res> get participant {
  
  return $JoinedParticipantCopyWith<$Res>(_self.participant, (value) {
    return _then(_self.copyWith(participant: value));
  });
}/// Create a copy of JoinResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RtcAccessCopyWith<$Res> get rtc {
  
  return $RtcAccessCopyWith<$Res>(_self.rtc, (value) {
    return _then(_self.copyWith(rtc: value));
  });
}
}


/// Adds pattern-matching-related methods to [JoinResponse].
extension JoinResponsePatterns on JoinResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _JoinResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _JoinResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _JoinResponse value)  $default,){
final _that = this;
switch (_that) {
case _JoinResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _JoinResponse value)?  $default,){
final _that = this;
switch (_that) {
case _JoinResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( JoinedMeeting meeting,  JoinedParticipant participant,  RtcAccess rtc,  String rejoinKey)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _JoinResponse() when $default != null:
return $default(_that.meeting,_that.participant,_that.rtc,_that.rejoinKey);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( JoinedMeeting meeting,  JoinedParticipant participant,  RtcAccess rtc,  String rejoinKey)  $default,) {final _that = this;
switch (_that) {
case _JoinResponse():
return $default(_that.meeting,_that.participant,_that.rtc,_that.rejoinKey);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( JoinedMeeting meeting,  JoinedParticipant participant,  RtcAccess rtc,  String rejoinKey)?  $default,) {final _that = this;
switch (_that) {
case _JoinResponse() when $default != null:
return $default(_that.meeting,_that.participant,_that.rtc,_that.rejoinKey);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _JoinResponse implements JoinResponse {
  const _JoinResponse({required this.meeting, required this.participant, required this.rtc, required this.rejoinKey});
  factory _JoinResponse.fromJson(Map<String, dynamic> json) => _$JoinResponseFromJson(json);

@override final  JoinedMeeting meeting;
@override final  JoinedParticipant participant;
@override final  RtcAccess rtc;
/// Secret for `POST /api/meetings/token`, valid on the same server only.
@override final  String rejoinKey;

/// Create a copy of JoinResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$JoinResponseCopyWith<_JoinResponse> get copyWith => __$JoinResponseCopyWithImpl<_JoinResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$JoinResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _JoinResponse&&(identical(other.meeting, meeting) || other.meeting == meeting)&&(identical(other.participant, participant) || other.participant == participant)&&(identical(other.rtc, rtc) || other.rtc == rtc)&&(identical(other.rejoinKey, rejoinKey) || other.rejoinKey == rejoinKey));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,meeting,participant,rtc,rejoinKey);
}



}

/// @nodoc
abstract mixin class _$JoinResponseCopyWith<$Res> implements $JoinResponseCopyWith<$Res> {
  factory _$JoinResponseCopyWith(_JoinResponse value, $Res Function(_JoinResponse) _then) = __$JoinResponseCopyWithImpl;
@override @useResult
$Res call({
 JoinedMeeting meeting, JoinedParticipant participant, RtcAccess rtc, String rejoinKey
});


@override $JoinedMeetingCopyWith<$Res> get meeting;@override $JoinedParticipantCopyWith<$Res> get participant;@override $RtcAccessCopyWith<$Res> get rtc;

}
/// @nodoc
class __$JoinResponseCopyWithImpl<$Res>
    implements _$JoinResponseCopyWith<$Res> {
  __$JoinResponseCopyWithImpl(this._self, this._then);

  final _JoinResponse _self;
  final $Res Function(_JoinResponse) _then;

/// Create a copy of JoinResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? meeting = null,Object? participant = null,Object? rtc = null,Object? rejoinKey = null,}) {
  return _then(_JoinResponse(
meeting: null == meeting ? _self.meeting : meeting // ignore: cast_nullable_to_non_nullable
as JoinedMeeting,participant: null == participant ? _self.participant : participant // ignore: cast_nullable_to_non_nullable
as JoinedParticipant,rtc: null == rtc ? _self.rtc : rtc // ignore: cast_nullable_to_non_nullable
as RtcAccess,rejoinKey: null == rejoinKey ? _self.rejoinKey : rejoinKey // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of JoinResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$JoinedMeetingCopyWith<$Res> get meeting {
  
  return $JoinedMeetingCopyWith<$Res>(_self.meeting, (value) {
    return _then(_self.copyWith(meeting: value));
  });
}/// Create a copy of JoinResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$JoinedParticipantCopyWith<$Res> get participant {
  
  return $JoinedParticipantCopyWith<$Res>(_self.participant, (value) {
    return _then(_self.copyWith(participant: value));
  });
}/// Create a copy of JoinResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RtcAccessCopyWith<$Res> get rtc {
  
  return $RtcAccessCopyWith<$Res>(_self.rtc, (value) {
    return _then(_self.copyWith(rtc: value));
  });
}
}


/// @nodoc
mixin _$JoinedMeeting {

 String get id; String get title;
/// Create a copy of JoinedMeeting
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$JoinedMeetingCopyWith<JoinedMeeting> get copyWith => _$JoinedMeetingCopyWithImpl<JoinedMeeting>(this as JoinedMeeting, _$identity);

  /// Serializes this JoinedMeeting to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as JoinedMeeting;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is JoinedMeeting&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as JoinedMeeting;
  return Object.hash(runtimeType,_this.id,_this.title);
}

@override
String toString() {
  final _this = this as JoinedMeeting;
  return 'JoinedMeeting(id: ${_this.id}, title: ${_this.title})';
}


}

/// @nodoc
abstract mixin class $JoinedMeetingCopyWith<$Res>  {
  factory $JoinedMeetingCopyWith(JoinedMeeting value, $Res Function(JoinedMeeting) _then) = _$JoinedMeetingCopyWithImpl;
@useResult
$Res call({
 String id, String title
});




}
/// @nodoc
class _$JoinedMeetingCopyWithImpl<$Res>
    implements $JoinedMeetingCopyWith<$Res> {
  _$JoinedMeetingCopyWithImpl(this._self, this._then);

  final JoinedMeeting _self;
  final $Res Function(JoinedMeeting) _then;

/// Create a copy of JoinedMeeting
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,}) {
  return _then(JoinedMeeting(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [JoinedMeeting].
extension JoinedMeetingPatterns on JoinedMeeting {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _JoinedMeeting value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _JoinedMeeting() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _JoinedMeeting value)  $default,){
final _that = this;
switch (_that) {
case _JoinedMeeting():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _JoinedMeeting value)?  $default,){
final _that = this;
switch (_that) {
case _JoinedMeeting() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _JoinedMeeting() when $default != null:
return $default(_that.id,_that.title);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title)  $default,) {final _that = this;
switch (_that) {
case _JoinedMeeting():
return $default(_that.id,_that.title);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title)?  $default,) {final _that = this;
switch (_that) {
case _JoinedMeeting() when $default != null:
return $default(_that.id,_that.title);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _JoinedMeeting implements JoinedMeeting {
  const _JoinedMeeting({required this.id, this.title = ''});
  factory _JoinedMeeting.fromJson(Map<String, dynamic> json) => _$JoinedMeetingFromJson(json);

@override final  String id;
@override@JsonKey() final  String title;

/// Create a copy of JoinedMeeting
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$JoinedMeetingCopyWith<_JoinedMeeting> get copyWith => __$JoinedMeetingCopyWithImpl<_JoinedMeeting>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$JoinedMeetingToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _JoinedMeeting&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title);
}

@override
String toString() {
    return 'JoinedMeeting(id: $id, title: $title)';
}


}

/// @nodoc
abstract mixin class _$JoinedMeetingCopyWith<$Res> implements $JoinedMeetingCopyWith<$Res> {
  factory _$JoinedMeetingCopyWith(_JoinedMeeting value, $Res Function(_JoinedMeeting) _then) = __$JoinedMeetingCopyWithImpl;
@override @useResult
$Res call({
 String id, String title
});




}
/// @nodoc
class __$JoinedMeetingCopyWithImpl<$Res>
    implements _$JoinedMeetingCopyWith<$Res> {
  __$JoinedMeetingCopyWithImpl(this._self, this._then);

  final _JoinedMeeting _self;
  final $Res Function(_JoinedMeeting) _then;

/// Create a copy of JoinedMeeting
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,}) {
  return _then(_JoinedMeeting(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$JoinedParticipant {

 String get identity; String get role;
/// Create a copy of JoinedParticipant
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$JoinedParticipantCopyWith<JoinedParticipant> get copyWith => _$JoinedParticipantCopyWithImpl<JoinedParticipant>(this as JoinedParticipant, _$identity);

  /// Serializes this JoinedParticipant to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as JoinedParticipant;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is JoinedParticipant&&(identical(other.identity, _this.identity) || other.identity == _this.identity)&&(identical(other.role, _this.role) || other.role == _this.role));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as JoinedParticipant;
  return Object.hash(runtimeType,_this.identity,_this.role);
}

@override
String toString() {
  final _this = this as JoinedParticipant;
  return 'JoinedParticipant(identity: ${_this.identity}, role: ${_this.role})';
}


}

/// @nodoc
abstract mixin class $JoinedParticipantCopyWith<$Res>  {
  factory $JoinedParticipantCopyWith(JoinedParticipant value, $Res Function(JoinedParticipant) _then) = _$JoinedParticipantCopyWithImpl;
@useResult
$Res call({
 String identity, String role
});




}
/// @nodoc
class _$JoinedParticipantCopyWithImpl<$Res>
    implements $JoinedParticipantCopyWith<$Res> {
  _$JoinedParticipantCopyWithImpl(this._self, this._then);

  final JoinedParticipant _self;
  final $Res Function(JoinedParticipant) _then;

/// Create a copy of JoinedParticipant
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? identity = null,Object? role = null,}) {
  return _then(JoinedParticipant(
identity: null == identity ? _self.identity : identity // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [JoinedParticipant].
extension JoinedParticipantPatterns on JoinedParticipant {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _JoinedParticipant value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _JoinedParticipant() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _JoinedParticipant value)  $default,){
final _that = this;
switch (_that) {
case _JoinedParticipant():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _JoinedParticipant value)?  $default,){
final _that = this;
switch (_that) {
case _JoinedParticipant() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String identity,  String role)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _JoinedParticipant() when $default != null:
return $default(_that.identity,_that.role);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String identity,  String role)  $default,) {final _that = this;
switch (_that) {
case _JoinedParticipant():
return $default(_that.identity,_that.role);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String identity,  String role)?  $default,) {final _that = this;
switch (_that) {
case _JoinedParticipant() when $default != null:
return $default(_that.identity,_that.role);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _JoinedParticipant implements JoinedParticipant {
  const _JoinedParticipant({required this.identity, required this.role});
  factory _JoinedParticipant.fromJson(Map<String, dynamic> json) => _$JoinedParticipantFromJson(json);

@override final  String identity;
@override final  String role;

/// Create a copy of JoinedParticipant
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$JoinedParticipantCopyWith<_JoinedParticipant> get copyWith => __$JoinedParticipantCopyWithImpl<_JoinedParticipant>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$JoinedParticipantToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _JoinedParticipant&&(identical(other.identity, identity) || other.identity == identity)&&(identical(other.role, role) || other.role == role));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,identity,role);
}

@override
String toString() {
    return 'JoinedParticipant(identity: $identity, role: $role)';
}


}

/// @nodoc
abstract mixin class _$JoinedParticipantCopyWith<$Res> implements $JoinedParticipantCopyWith<$Res> {
  factory _$JoinedParticipantCopyWith(_JoinedParticipant value, $Res Function(_JoinedParticipant) _then) = __$JoinedParticipantCopyWithImpl;
@override @useResult
$Res call({
 String identity, String role
});




}
/// @nodoc
class __$JoinedParticipantCopyWithImpl<$Res>
    implements _$JoinedParticipantCopyWith<$Res> {
  __$JoinedParticipantCopyWithImpl(this._self, this._then);

  final _JoinedParticipant _self;
  final $Res Function(_JoinedParticipant) _then;

/// Create a copy of JoinedParticipant
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? identity = null,Object? role = null,}) {
  return _then(_JoinedParticipant(
identity: null == identity ? _self.identity : identity // ignore: cast_nullable_to_non_nullable
as String,role: null == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$RtcAccess {

 Uri get url; String get token; int get expiresAt;
/// Create a copy of RtcAccess
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RtcAccessCopyWith<RtcAccess> get copyWith => _$RtcAccessCopyWithImpl<RtcAccess>(this as RtcAccess, _$identity);

  /// Serializes this RtcAccess to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RtcAccess;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RtcAccess&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.token, _this.token) || other.token == _this.token)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RtcAccess;
  return Object.hash(runtimeType,_this.url,_this.token,_this.expiresAt);
}



}

/// @nodoc
abstract mixin class $RtcAccessCopyWith<$Res>  {
  factory $RtcAccessCopyWith(RtcAccess value, $Res Function(RtcAccess) _then) = _$RtcAccessCopyWithImpl;
@useResult
$Res call({
 Uri url, String token, int expiresAt
});




}
/// @nodoc
class _$RtcAccessCopyWithImpl<$Res>
    implements $RtcAccessCopyWith<$Res> {
  _$RtcAccessCopyWithImpl(this._self, this._then);

  final RtcAccess _self;
  final $Res Function(RtcAccess) _then;

/// Create a copy of RtcAccess
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? url = null,Object? token = null,Object? expiresAt = null,}) {
  return _then(RtcAccess(
url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as Uri,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [RtcAccess].
extension RtcAccessPatterns on RtcAccess {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RtcAccess value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RtcAccess() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RtcAccess value)  $default,){
final _that = this;
switch (_that) {
case _RtcAccess():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RtcAccess value)?  $default,){
final _that = this;
switch (_that) {
case _RtcAccess() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Uri url,  String token,  int expiresAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RtcAccess() when $default != null:
return $default(_that.url,_that.token,_that.expiresAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Uri url,  String token,  int expiresAt)  $default,) {final _that = this;
switch (_that) {
case _RtcAccess():
return $default(_that.url,_that.token,_that.expiresAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Uri url,  String token,  int expiresAt)?  $default,) {final _that = this;
switch (_that) {
case _RtcAccess() when $default != null:
return $default(_that.url,_that.token,_that.expiresAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RtcAccess implements RtcAccess {
  const _RtcAccess({required this.url, required this.token, required this.expiresAt});
  factory _RtcAccess.fromJson(Map<String, dynamic> json) => _$RtcAccessFromJson(json);

@override final  Uri url;
@override final  String token;
@override final  int expiresAt;

/// Create a copy of RtcAccess
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RtcAccessCopyWith<_RtcAccess> get copyWith => __$RtcAccessCopyWithImpl<_RtcAccess>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RtcAccessToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RtcAccess&&(identical(other.url, url) || other.url == url)&&(identical(other.token, token) || other.token == token)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,url,token,expiresAt);
}



}

/// @nodoc
abstract mixin class _$RtcAccessCopyWith<$Res> implements $RtcAccessCopyWith<$Res> {
  factory _$RtcAccessCopyWith(_RtcAccess value, $Res Function(_RtcAccess) _then) = __$RtcAccessCopyWithImpl;
@override @useResult
$Res call({
 Uri url, String token, int expiresAt
});




}
/// @nodoc
class __$RtcAccessCopyWithImpl<$Res>
    implements _$RtcAccessCopyWith<$Res> {
  __$RtcAccessCopyWithImpl(this._self, this._then);

  final _RtcAccess _self;
  final $Res Function(_RtcAccess) _then;

/// Create a copy of RtcAccess
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? url = null,Object? token = null,Object? expiresAt = null,}) {
  return _then(_RtcAccess(
url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as Uri,token: null == token ? _self.token : token // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
