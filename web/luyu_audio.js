/* 旅语 · 浏览器录音与语音合成桥
 *
 * 没有第三方录音库：MediaRecorder + getUserMedia 就够用。
 * 音频留在浏览器内存（blob 表），只把 id 与时长交给 Dart。
 * 需要麦克风时的权限拒绝走 Promise<boolean>，Dart 侧不会收到异常。
 */
(function () {
  'use strict';

  var state = {
    stream: null,
    recorder: null,
    chunks: [],
    blobs: {},
    seq: 0,
    startedAt: 0,
  };

  function hasMedia() {
    return !!(window.MediaRecorder && navigator.mediaDevices && navigator.mediaDevices.getUserMedia);
  }

  async function ensurePermission() {
    if (!hasMedia()) return false;
    if (state.stream && state.stream.active) return true;
    try {
      state.stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      return true;
    } catch (err) {
      return false;
    }
  }

  async function start() {
    if (!hasMedia()) return false;
    if (state.recorder && state.recorder.state === 'recording') return true;
    var ok = await ensurePermission();
    if (!ok) return false;
    state.chunks = [];
    try {
      state.recorder = new MediaRecorder(state.stream);
    } catch (err) {
      return false;
    }
    state.recorder.ondataavailable = function (event) {
      if (event.data && event.data.size > 0) state.chunks.push(event.data);
    };
    state.recorder.start(200);
    state.startedAt = performance.now();
    return true;
  }

  function stop() {
    return new Promise(function (resolve) {
      var rec = state.recorder;
      if (!rec || rec.state === 'inactive') {
        resolve(null);
        return;
      }
      var mime = (state.chunks[0] && state.chunks[0].type) || 'audio/webm';
      rec.onstop = function () {
        var blob = new Blob(state.chunks, { type: mime });
        var id = 'rec-' + (++state.seq);
        state.blobs[id] = blob;
        state.recorder = null;
        resolve({
          id: id,
          duration: Math.max(0, (performance.now() - state.startedAt) / 1000),
        });
      };
      rec.stop();
    });
  }

  function play(id) {
    var blob = state.blobs[id];
    if (!blob) return;
    var url = URL.createObjectURL(blob);
    var audio = new Audio(url);
    audio.onended = function () { URL.revokeObjectURL(url); };
    audio.onerror = function () { URL.revokeObjectURL(url); };
    audio.play();
  }

  function tts(text, rate) {
    if (!('speechSynthesis' in window)) return;
    var utter = new SpeechSynthesisUtterance(String(text));
    utter.lang = 'zh-CN';
    utter.rate = rate || 1.0;
    window.speechSynthesis.cancel();
    window.speechSynthesis.speak(utter);
  }

  function stopTts() {
    if ('speechSynthesis' in window) window.speechSynthesis.cancel();
  }

  /* 播放一条 assets/audio 下的示范音（media.json 登记过的 mp3）。
   * 同一时间只保留一个 audio 元素；换句先停旧的。
   * 返回 Promise<boolean>：解码失败 / 浏览器拦截自动播放时为 false，
   * Dart 侧会回退到 TTS。 */
  var assetAudio = null;

  function stopAsset() {
    if (!assetAudio) return;
    try {
      assetAudio.pause();
      assetAudio.currentTime = 0;
    } catch (err) {}
    assetAudio = null;
  }

  function playUrl(url) {
    stopTts();
    stopAsset();
    if (!window.Audio) return Promise.resolve(false);
    return new Promise(function (resolve) {
      var audio = new Audio(String(url));
      assetAudio = audio;
      audio.onended = function () {
        if (assetAudio === audio) assetAudio = null;
        resolve(true);
      };
      audio.onerror = function () {
        if (assetAudio === audio) assetAudio = null;
        resolve(false);
      };
      var started = audio.play();
      if (started && typeof started.then === 'function') {
        started.catch(function () {
          if (assetAudio === audio) assetAudio = null;
          resolve(false);
        });
      }
    });
  }

  window.luyuAudio = {
    ensurePermission: ensurePermission,
    start: start,
    stop: stop,
    play: play,
    tts: tts,
    stopTts: stopTts,
    playUrl: playUrl,
    supported: {
      mediaRecorder: hasMedia(),
      tts: 'speechSynthesis' in window,
    },
  };
})();
