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

  /* 回放刚录下的片段；同一时间只保留一个回放元素，方便「停止播放」。 */
  var blobAudio = null;
  var blobUrl = null;

  function stopBlob() {
    if (blobAudio) {
      try { blobAudio.pause(); blobAudio.currentTime = 0; } catch (err) {}
      blobAudio = null;
    }
    if (blobUrl) {
      try { URL.revokeObjectURL(blobUrl); } catch (err) {}
      blobUrl = null;
    }
  }

  function play(id) {
    var blob = state.blobs[id];
    if (!blob) return;
    stopBlob();
    var url = URL.createObjectURL(blob);
    blobUrl = url;
    var audio = new Audio(url);
    blobAudio = audio;
    audio.onended = function () {
      if (blobAudio === audio) stopBlob();
      else URL.revokeObjectURL(url);
    };
    audio.onerror = function () {
      if (blobAudio === audio) stopBlob();
      else URL.revokeObjectURL(url);
    };
    var started = audio.play();
    if (started && typeof started.catch === 'function') {
      started.catch(function () {
        if (blobAudio === audio) stopBlob();
      });
    }
  }

  var ttsFinish = null;

  /* 返回 Promise<boolean>：朗读结束 / 出错 / 被 stopTts 取消时才 resolve，
   * Dart 侧用它来开关「播放中」动效。 */
  function tts(text, rate) {
    if (!('speechSynthesis' in window)) return Promise.resolve(false);
    stopTts();
    stopAsset();
    return new Promise(function (resolve) {
      var done = false;
      var finish = function (ok) {
        if (done) return;
        done = true;
        if (ttsFinish === finish) ttsFinish = null;
        resolve(ok);
      };
      ttsFinish = finish;
      var utter = new SpeechSynthesisUtterance(String(text));
      utter.lang = 'zh-CN';
      utter.rate = rate || 1.0;
      utter.onend = function () { finish(true); };
      utter.onerror = function () { finish(false); };
      window.speechSynthesis.cancel();
      window.speechSynthesis.speak(utter);
    });
  }

  function stopTts() {
    if (ttsFinish) ttsFinish(false);
    if ('speechSynthesis' in window) window.speechSynthesis.cancel();
  }

  function pauseTts() {
    if ('speechSynthesis' in window && window.speechSynthesis.speaking) {
      try { window.speechSynthesis.pause(); } catch (err) {}
    }
  }

  function resumeTts() {
    if ('speechSynthesis' in window && window.speechSynthesis.paused) {
      try { window.speechSynthesis.resume(); } catch (err) {}
    }
  }

  /* 播放一条 assets/audio 下的示范音（media.json 登记过的 mp3）。
   * 同一时间只保留一个 audio 元素；换句先停旧的。
   * 返回 Promise<boolean>：解码失败 / 浏览器拦截自动播放时为 false，
   * Dart 侧会回退到 TTS。 */
  var assetAudio = null;
  var assetFinish = null;

  function stopAsset() {
    if (assetAudio) {
      try {
        assetAudio.pause();
        assetAudio.currentTime = 0;
      } catch (err) {}
      assetAudio = null;
    }
    if (assetFinish) assetFinish(false);
  }

  function pauseAsset() {
    if (!assetAudio) return;
    try { assetAudio.pause(); } catch (err) {}
  }

  function resumeAsset() {
    if (!assetAudio) return;
    var audio = assetAudio;
    var started;
    try {
      started = audio.play();
    } catch (err) {
      if (assetAudio === audio) assetAudio = null;
      if (assetFinish) assetFinish(false);
      return;
    }
    if (started && typeof started.catch === 'function') {
      started.catch(function () {
        if (assetAudio === audio) assetAudio = null;
        if (assetFinish) assetFinish(false);
      });
    }
  }

  function playUrl(url) {
    stopTts();
    stopAsset();
    if (!window.Audio) return Promise.resolve(false);
    return new Promise(function (resolve) {
      var done = false;
      var finish = function (ok) {
        if (done) return;
        done = true;
        if (assetFinish === finish) assetFinish = null;
        resolve(ok);
      };
      assetFinish = finish;
      var audio = new Audio(String(url));
      assetAudio = audio;
      audio.onended = function () {
        if (assetAudio === audio) assetAudio = null;
        finish(true);
      };
      audio.onerror = function () {
        if (assetAudio === audio) assetAudio = null;
        finish(false);
      };
      var started = audio.play();
      if (started && typeof started.then === 'function') {
        started.catch(function () {
          if (assetAudio === audio) assetAudio = null;
          finish(false);
        });
      }
    });
  }

  /* ---------- PCM 录音：跟读打分要 WAV，MediaRecorder 的 webm 解不了 ---------- */
  var pcm = {
    ctx: null,
    src: null,
    proc: null,
    chunks: [],
    active: false,
    sr: 48000,
    startedAt: 0,
  };

  function pcmSupported() {
    return !!(window.AudioContext || window.webkitAudioContext);
  }

  async function startPcm() {
    if (!pcmSupported()) return false;
    var ok = await ensurePermission();
    if (!ok) return false;
    try {
      var Ctx = window.AudioContext || window.webkitAudioContext;
      pcm.ctx = new Ctx();
      if (pcm.ctx.state === 'suspended') await pcm.ctx.resume();
      pcm.src = pcm.ctx.createMediaStreamSource(state.stream);
      pcm.proc = pcm.ctx.createScriptProcessor(4096, 1, 1);
      pcm.chunks = [];
      pcm.proc.onaudioprocess = function (event) {
        pcm.chunks.push(new Float32Array(event.inputBuffer.getChannelData(0)));
      };
      pcm.src.connect(pcm.proc);
      pcm.proc.connect(pcm.ctx.destination);
      pcm.active = true;
      pcm.sr = pcm.ctx.sampleRate || 48000;
      pcm.startedAt = performance.now();
      return true;
    } catch (err) {
      return false;
    }
  }

  function pcmFlat() {
    var total = 0;
    for (var i = 0; i < pcm.chunks.length; i++) total += pcm.chunks[i].length;
    var out = new Float32Array(total);
    var offset = 0;
    for (var j = 0; j < pcm.chunks.length; j++) {
      out.set(pcm.chunks[j], offset);
      offset += pcm.chunks[j].length;
    }
    return out;
  }

  /* 线性插值降到 16k，和 Dart 侧 WavDecoder 的假设一致。 */
  function resample16k(input, sr) {
    if (sr === 16000) return input;
    var step = sr / 16000;
    var outLen = Math.floor(input.length / step);
    var out = new Float32Array(outLen);
    for (var i = 0; i < outLen; i++) {
      var pos = i * step;
      var i0 = Math.floor(pos);
      var i1 = Math.min(i0 + 1, input.length - 1);
      var t = pos - i0;
      out[i] = input[i0] * (1 - t) + input[i1] * t;
    }
    return out;
  }

  function encodeWav(float32) {
    var buffer = new ArrayBuffer(44 + float32.length * 2);
    var view = new DataView(buffer);
    function writeString(offset, text) {
      for (var i = 0; i < text.length; i++) view.setUint8(offset + i, text.charCodeAt(i));
    }
    writeString(0, 'RIFF');
    view.setUint32(4, 36 + float32.length * 2, true);
    writeString(8, 'WAVE');
    writeString(12, 'fmt ');
    view.setUint32(16, 16, true);
    view.setUint16(20, 1, true);
    view.setUint16(22, 1, true);
    view.setUint32(24, 16000, true);
    view.setUint32(28, 32000, true);
    view.setUint16(32, 2, true);
    view.setUint16(34, 16, true);
    writeString(36, 'data');
    view.setUint32(40, float32.length * 2, true);
    var offset = 44;
    for (var k = 0; k < float32.length; k++, offset += 2) {
      var sample = Math.max(-1, Math.min(1, float32[k]));
      view.setInt16(offset, sample < 0 ? sample * 0x8000 : sample * 0x7fff, true);
    }
    return new Blob([buffer], { type: 'audio/wav' });
  }

  function stopPcm() {
    return new Promise(function (resolve) {
      if (!pcm.active) {
        resolve(null);
        return;
      }
      pcm.active = false;
      var duration = Math.max(0, (performance.now() - pcm.startedAt) / 1000);
      try { pcm.proc.disconnect(); } catch (err) {}
      try { pcm.src.disconnect(); } catch (err) {}
      try { pcm.ctx.close(); } catch (err) {}
      var blob = encodeWav(resample16k(pcmFlat(), pcm.sr));
      var id = 'rec-' + (++state.seq);
      state.blobs[id] = blob;
      pcm.chunks = [];
      var reader = new FileReader();
      reader.onloadend = function () {
        var text = String(reader.result || '');
        var base64 = text.indexOf(',') >= 0 ? text.split(',')[1] : '';
        resolve({ id: id, duration: duration, mime: 'audio/wav', base64: base64 });
      };
      reader.onerror = function () { resolve(null); };
      reader.readAsDataURL(blob);
    });
  }

  window.luyuAudio = {
    ensurePermission: ensurePermission,
    start: start,
    stop: stop,
    play: play,
    stopBlob: stopBlob,
    tts: tts,
    stopTts: stopTts,
    pauseTts: pauseTts,
    resumeTts: resumeTts,
    playUrl: playUrl,
    stopAsset: stopAsset,
    pauseAsset: pauseAsset,
    resumeAsset: resumeAsset,
    startPcm: startPcm,
    stopPcm: stopPcm,
    supported: {
      mediaRecorder: hasMedia(),
      pcm: pcmSupported(),
      tts: 'speechSynthesis' in window,
    },
  };
})();
