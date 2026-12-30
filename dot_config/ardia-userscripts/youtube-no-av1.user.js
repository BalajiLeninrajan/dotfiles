// ==UserScript==
// @name         YouTube without AV1
// @namespace    balaji
// @version      1.0.0
// @description  Report AV1 as unsupported, so YouTube sends VP9, which this GPU can decode
// @match        https://*.youtube.com/*
// @match        https://*.youtube-nocookie.com/*
// @run-at       document-start
// @inject-into  page
// ==/UserScript==

const av1 = /\bav0?1\b/i;

if (window.MediaSource) {
  const isTypeSupported = MediaSource.isTypeSupported.bind(MediaSource);
  MediaSource.isTypeSupported = (type) => !av1.test(type) && isTypeSupported(type);
}

const canPlayType = HTMLMediaElement.prototype.canPlayType;
HTMLMediaElement.prototype.canPlayType = function (type) {
  return av1.test(type) ? "" : canPlayType.call(this, type);
};

if (navigator.mediaCapabilities) {
  const decodingInfo = navigator.mediaCapabilities.decodingInfo.bind(navigator.mediaCapabilities);
  navigator.mediaCapabilities.decodingInfo = (config) =>
    av1.test(config?.video?.contentType ?? "")
      ? Promise.resolve({ supported: false, smooth: false, powerEfficient: false })
      : decodingInfo(config);
}
