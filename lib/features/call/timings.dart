// 통화 관련 모든 시간 상수의 단일 진실 원천 (ADR-030). 코드 어디에서도
// 하드코딩된 Duration(...) 사용을 금지하고 여기서만 정의·import 한다.

const countdownDuration = Duration(milliseconds: 1500);
const countdownTick = Duration(milliseconds: 300);

const silenceTick = Duration(milliseconds: 100);
const elapsedTick = Duration(seconds: 1);

const sttListenFor = Duration(seconds: 30);
const sttPauseFor = Duration(milliseconds: 1500);
const sttExtraWaitIfEmpty = Duration(milliseconds: 2500);

const silenceSoften1 = Duration(seconds: 4);
const silenceSoften1FirstTurn = Duration(seconds: 6);
const silenceSoften2 = Duration(seconds: 8);
const silenceEndProposal = Duration(seconds: 15);

const endConfirmThreshold = Duration(seconds: 30);
const closingModeAt = Duration(minutes: 2, seconds: 30);
const hardWrapAt = Duration(minutes: 3, seconds: 30);

const bgDiscardTimeout = Duration(minutes: 10);

const llmTimeout = Duration(seconds: 10);
const summarizeTimeout = Duration(seconds: 15);
const ttsTimeout = Duration(seconds: 20);

const llmBackoffBase = Duration(milliseconds: 500);
const llmRateLimitFallbackDelay = Duration(seconds: 1);
const hiveWriteWrap = Duration(seconds: 5);

const micRewardOnceDailyKey = 'mic_reward_last_shown';
