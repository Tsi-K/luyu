import '../../core/app_language.dart';
import 'ayou_assistant_models.dart' show AyouBubbleKind;
import 'ayou_character_models.dart';

/// 控制器交给纯解析器的全部角色输入。把时间、导览、聊天和答题拆成显式
/// 信号后，状态机可以脱离 Widget 测试，也能被宿主用其他事件源驱动。
class AyouCharacterSignals {
  const AyouCharacterSignals({
    this.guidedTourReveal = false,
    this.chatOpen = false,
    this.sending = false,
    this.chatError = false,
    this.hasMessages = false,
    this.lastMessageFromAssistant = false,
    this.inQuestion = false,
    this.recentlyCorrect = false,
    this.recentlyWrong = false,
    this.bubbleKind,
    this.studyElapsed,
  });

  /// 新手导览最后一步把阿游显示出来：先挥手问好。
  final bool guidedTourReveal;

  final bool chatOpen;
  final bool sending;
  final bool chatError;
  final bool hasMessages;
  final bool lastMessageFromAssistant;

  /// 当前在题目页或已上报题目上下文：没有更强状态时专注倾听。
  final bool inQuestion;

  /// 刚答对（短时开心）或刚答错（短时思考）。
  final bool recentlyCorrect;
  final bool recentlyWrong;

  /// 只传当前已展开的气泡类型；收起或没有气泡时为 null。
  final AyouBubbleKind? bubbleKind;

  /// 从本段学习首次互动到现在的时长。
  final Duration? studyElapsed;
}

/// 把信号解析成唯一的角色姿势与时间提醒。
///
/// 优先级：导览展示 > 聊天 > 答题反馈 > 已展开气泡 > 久学 > 夜间困倦 >
/// 题目倾听 > 待机。久学位于题目倾听和夜间之前，确保连续刷题 45 分钟后
/// 仍会站起来提醒休息，而不是安静地继续听。
AyouCharacterState resolveAyouCharacterState({
  required AyouCharacterSignals signals,
  required DateTime now,
  required AppLanguage language,
  String? lookId,
  AyouCharacterReminderProvider? reminderProvider,
  Duration longStudyAfter = ayouLongStudyAfter,
}) {
  final AyouDayPeriod period = ayouDayPeriodAt(now);
  final AyouTimeReminderKind reminderKind = ayouTimeReminderKindAt(
    now,
    studyElapsed: signals.studyElapsed,
    longStudyAfter: longStudyAfter,
  );
  final bool longStudy = reminderKind == AyouTimeReminderKind.longStudy;
  final String? injected = reminderProvider?.call(reminderKind, language);
  final String reminderText = ayouTimeReminderText(
    reminderKind,
    language,
    override: injected,
  );

  AyouCharacterPose pose;
  if (signals.guidedTourReveal) {
    pose = AyouCharacterPose.greeting;
  } else if (signals.chatOpen) {
    if (signals.sending) {
      pose = AyouCharacterPose.thinking;
    } else if (signals.chatError) {
      pose = AyouCharacterPose.listening;
    } else if (signals.hasMessages && signals.lastMessageFromAssistant) {
      pose = AyouCharacterPose.explaining;
    } else {
      pose = AyouCharacterPose.listening;
    }
  } else if (signals.recentlyCorrect) {
    pose = AyouCharacterPose.happy;
  } else if (signals.bubbleKind != null) {
    switch (signals.bubbleKind!) {
      case AyouBubbleKind.home:
        pose = AyouCharacterPose.reminding;
      case AyouBubbleKind.wrong:
        pose = AyouCharacterPose.thinking;
      case AyouBubbleKind.stay:
      case AyouBubbleKind.pageHint:
      case AyouBubbleKind.model:
        pose = AyouCharacterPose.explaining;
      case AyouBubbleKind.greeting:
        if (reminderKind == AyouTimeReminderKind.morning) {
          pose = AyouCharacterPose.greeting;
        } else if (reminderKind == AyouTimeReminderKind.night) {
          pose = AyouCharacterPose.sleepy;
        } else {
          pose = AyouCharacterPose.reminding;
        }
    }
  } else if (signals.recentlyWrong) {
    pose = AyouCharacterPose.thinking;
  } else if (longStudy) {
    pose = AyouCharacterPose.reminding;
  } else if (period == AyouDayPeriod.night) {
    pose = AyouCharacterPose.sleepy;
  } else if (signals.inQuestion) {
    pose = AyouCharacterPose.listening;
  } else {
    pose = AyouCharacterPose.idle;
  }

  return AyouCharacterState(
    pose: pose,
    look: ayouCharacterLookById(lookId).look,
    period: period,
    reminderKind: reminderKind,
    reminderText: reminderText,
    longStudy: longStudy,
    language: language,
  );
}
