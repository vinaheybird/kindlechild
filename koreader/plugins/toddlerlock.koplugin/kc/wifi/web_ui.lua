-- Embedded single-page Vietnamese drag-and-drop Web UI for KindleChild Wi-Fi Receiver
-- Namespace: kc.wifi.web_ui
-- Zero external CDN/fonts; works on PC and mobile browsers on the same LAN.

local HTML = [===[<!DOCTYPE html>
<html lang="vi">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1">
<title>KindleChild — Gửi sách qua Wi-Fi</title>
<style>
  * { box-sizing: border-box; }
  body {
    margin: 0;
    padding: 16px;
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
    background: #f4f6f8;
    color: #182026;
    line-height: 1.45;
  }
  .wrap {
    max-width: 720px;
    margin: 0 auto;
    background: #ffffff;
    border: 1px solid #d8dee4;
    border-radius: 16px;
    padding: 20px;
    box-shadow: 0 2px 10px rgba(0, 0, 0, 0.05);
  }
  header h1 {
    margin: 0 0 4px 0;
    font-size: 22px;
    letter-spacing: -0.01em;
  }
  header p {
    margin: 0 0 10px 0;
    font-size: 14px;
    color: #5c6b77;
  }
  .storage {
    display: inline-block;
    font-size: 12px;
    font-weight: 600;
    color: #334155;
    background: #f1f5f9;
    border: 1px solid #cbd5e1;
    border-radius: 99px;
    padding: 4px 10px;
    margin-bottom: 14px;
  }
  .opt-row {
    display: flex;
    align-items: center;
    gap: 8px;
    font-size: 13px;
    color: #334155;
    margin: -6px 0 14px 2px;
    cursor: pointer;
    user-select: none;
  }
  .opt-row input {
    width: 16px;
    height: 16px;
    cursor: pointer;
  }
  .tabs {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 10px;
    margin-bottom: 16px;
  }
  .tab {
    appearance: none;
    border: 2px solid #cbd5e1;
    background: #f8fafc;
    color: #334155;
    border-radius: 12px;
    padding: 14px 10px;
    font-size: 16px;
    font-weight: 700;
    cursor: pointer;
    text-align: center;
    transition: all 0.12s ease;
  }
  .tab small {
    display: block;
    font-size: 12px;
    font-weight: 500;
    opacity: 0.8;
    margin-top: 2px;
  }
  .tab.active {
    background: #111827;
    color: #ffffff;
    border-color: #111827;
  }
  .dropzone {
    border: 2.5px dashed #64748b;
    border-radius: 14px;
    padding: 28px 16px;
    text-align: center;
    background: #f8fafc;
    cursor: pointer;
    transition: border-color 0.12s ease, background 0.12s ease;
    margin-bottom: 16px;
  }
  .dropzone.dragover {
    border-color: #111827;
    background: #e2e8f0;
  }
  .dropzone strong {
    display: block;
    font-size: 17px;
    margin-bottom: 6px;
  }
  .dropzone span {
    display: block;
    font-size: 13px;
    color: #475569;
    margin-bottom: 12px;
  }
  .pick-btn {
    display: inline-block;
    background: #111827;
    color: #ffffff;
    border: none;
    border-radius: 10px;
    padding: 10px 18px;
    font-size: 14px;
    font-weight: 600;
    cursor: pointer;
  }
  #fileInput {
    display: none;
  }
  .queue {
    margin-bottom: 18px;
  }
  .queue-item {
    border: 1px solid #e2e8f0;
    border-radius: 10px;
    padding: 10px 12px;
    margin-bottom: 8px;
    background: #fff;
  }
  .queue-top {
    display: flex;
    justify-content: space-between;
    gap: 10px;
    font-size: 14px;
    margin-bottom: 6px;
  }
  .queue-name {
    font-weight: 600;
    word-break: break-all;
  }
  .queue-status {
    white-space: nowrap;
    font-size: 13px;
    color: #475569;
  }
  .queue-status.ok { color: #15803d; font-weight: 600; }
  .queue-status.err { color: #b91c1c; font-weight: 600; }
  .queue-right {
    display: flex;
    align-items: center;
    gap: 8px;
    flex-shrink: 0;
  }
  .retry-btn {
    border: 1px solid #cbd5e1;
    background: #f8fafc;
    color: #0f172a;
    border-radius: 7px;
    padding: 3px 9px;
    font-size: 12px;
    font-weight: 600;
    cursor: pointer;
    flex-shrink: 0;
  }
  .bar {
    height: 8px;
    background: #e2e8f0;
    border-radius: 99px;
    overflow: hidden;
  }
  .bar > div {
    height: 100%;
    width: 0%;
    background: #111827;
    transition: width 0.08s linear;
  }
  .bar.ok > div { background: #16a34a; }
  .bar.err > div { background: #dc2626; }
  .list-head {
    display: flex;
    justify-content: space-between;
    align-items: center;
    margin-bottom: 10px;
    padding-top: 8px;
    border-top: 1px solid #e5e7eb;
  }
  .list-head h2 {
    margin: 0;
    font-size: 16px;
  }
  .refresh-btn {
    border: 1px solid #cbd5e1;
    background: #fff;
    border-radius: 8px;
    padding: 6px 12px;
    font-size: 13px;
    cursor: pointer;
  }
  .book-list {
    list-style: none;
    margin: 0;
    padding: 0;
  }
  .book-item {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 10px;
    border: 1px solid #e5e7eb;
    border-radius: 10px;
    padding: 10px 12px;
    margin-bottom: 8px;
    background: #fcfcfd;
  }
  .book-info {
    min-width: 0;
    flex: 1;
  }
  .book-name {
    font-size: 14px;
    font-weight: 600;
    word-break: break-word;
  }
  .book-meta {
    margin-top: 3px;
    font-size: 12px;
    color: #64748b;
    display: flex;
    align-items: center;
    gap: 6px;
  }
  .badge {
    display: inline-block;
    background: #111827;
    color: #fff;
    font-size: 10px;
    font-weight: 700;
    padding: 2px 6px;
    border-radius: 5px;
    letter-spacing: 0.03em;
  }
  .del-btn {
    border: 1px solid #fca5a5;
    background: #fef2f2;
    color: #b91c1c;
    border-radius: 8px;
    padding: 7px 12px;
    font-size: 13px;
    font-weight: 600;
    cursor: pointer;
    flex-shrink: 0;
  }
  .empty {
    text-align: center;
    color: #64748b;
    font-size: 14px;
    padding: 22px 10px;
    border: 1px dashed #cbd5e1;
    border-radius: 10px;
  }
</style>
</head>
<body>
<div class="wrap">
  <header>
    <h1>KindleChild — Gửi sách qua Wi-Fi</h1>
    <p>Chọn thư mục đích, kéo-thả hoặc chọn nhiều file sách từ máy tính / điện thoại.</p>
    <div class="storage" id="storageInfo" style="display:none"></div>
  </header>

  <div class="tabs">
    <button type="button" class="tab active" id="tabBe" data-target="be">
      Sách của Bé
      <small>Books_Be · Tự khóa khi đọc</small>
    </button>
    <button type="button" class="tab" id="tabBoMe" data-target="bome">
      Sách Bố Mẹ
      <small>Books_BoMe · EPUB / PDF / CBZ</small>
    </button>
  </div>

  <div class="dropzone" id="dropzone">
    <strong id="dropTitle">Thả sách vào "Sách của Bé"</strong>
    <span>Hỗ trợ: .cbz, .cbr, .cb7, .cbt, .epub, .pdf, .mobi, .azw3, .azw, .fb2, .txt, .djvu</span>
    <button type="button" class="pick-btn" id="pickBtn">Chọn file sách</button>
    <input type="file" id="fileInput" multiple accept=".cbz,.cbr,.cb7,.cbt,.epub,.pdf,.mobi,.azw3,.azw,.fb2,.txt,.djvu">
  </div>

  <label class="opt-row">
    <input type="checkbox" id="overwriteChk">
    Ghi đè nếu trùng tên (mặc định sẽ tự thêm số thứ tự)
  </label>

  <div class="queue" id="queue"></div>

  <div class="list-head">
    <h2 id="listTitle">Sách hiện có (Sách của Bé)</h2>
    <button type="button" class="refresh-btn" id="refreshBtn">Làm mới</button>
  </div>
  <ul class="book-list" id="bookList"></ul>
</div>

<script>
(function () {
  var currentTarget = "be";
  var uploading = false;
  var pending = [];

  var tabBe = document.getElementById("tabBe");
  var tabBoMe = document.getElementById("tabBoMe");
  var dropzone = document.getElementById("dropzone");
  var dropTitle = document.getElementById("dropTitle");
  var pickBtn = document.getElementById("pickBtn");
  var fileInput = document.getElementById("fileInput");
  var overwriteChk = document.getElementById("overwriteChk");
  var storageInfo = document.getElementById("storageInfo");
  var queueEl = document.getElementById("queue");
  var listTitle = document.getElementById("listTitle");
  var refreshBtn = document.getElementById("refreshBtn");
  var bookList = document.getElementById("bookList");

  function targetLabel(t) {
    return t === "be" ? "Sách của Bé" : "Sách Bố Mẹ";
  }

  function formatSize(bytes) {
    var n = Number(bytes) || 0;
    if (n >= 1048576) return (n / 1048576).toFixed(1) + " MB";
    if (n >= 1024) return (n / 1024).toFixed(1) + " KB";
    return n + " B";
  }

  function setTarget(t) {
    currentTarget = t;
    tabBe.classList.toggle("active", t === "be");
    tabBoMe.classList.toggle("active", t === "bome");
    dropTitle.textContent = 'Thả sách vào "' + targetLabel(t) + '"';
    listTitle.textContent = "Sách hiện có (" + targetLabel(t) + ")";
    loadList();
  }

  function loadList() {
    var target = currentTarget;
    bookList.innerHTML = '<li class="empty">Đang tải danh sách...</li>';
    fetch("/api/list?target=" + encodeURIComponent(target), { cache: "no-store" })
      .then(function (res) { return res.json(); })
      .then(function (data) {
        if (target !== currentTarget) return;
        if (!data || !data.ok) {
          bookList.innerHTML = '<li class="empty">Không đọc được danh sách sách.</li>';
          return;
        }
        if (typeof data.free_mb === "number") {
          storageInfo.style.display = "inline-block";
          storageInfo.textContent = "Bộ nhớ trống Kindle: " + data.free_mb + " MB";
        }
        var files = data.files || [];
        if (files.length === 0) {
          bookList.innerHTML = '<li class="empty">Thư mục này chưa có sách nào.</li>';
          return;
        }
        bookList.innerHTML = "";
        files.forEach(function (f) {
          var li = document.createElement("li");
          li.className = "book-item";

          var info = document.createElement("div");
          info.className = "book-info";

          var nameEl = document.createElement("div");
          nameEl.className = "book-name";
          nameEl.textContent = f.name;

          var meta = document.createElement("div");
          meta.className = "book-meta";
          var badge = document.createElement("span");
          badge.className = "badge";
          badge.textContent = f.ext || "BOOK";
          var sz = document.createElement("span");
          sz.textContent = formatSize(f.size);
          meta.appendChild(badge);
          meta.appendChild(sz);

          info.appendChild(nameEl);
          info.appendChild(meta);

          var del = document.createElement("button");
          del.type = "button";
          del.className = "del-btn";
          del.textContent = "Xóa";
          del.addEventListener("click", function () {
            deleteBook(target, f.name);
          });

          li.appendChild(info);
          li.appendChild(del);
          bookList.appendChild(li);
        });
      })
      .catch(function () {
        if (target !== currentTarget) return;
        bookList.innerHTML = '<li class="empty">Mất kết nối tới Kindle. Hãy kiểm tra Wi-Fi.</li>';
      });
  }

  function deleteBook(target, name) {
    if (!confirm('Xóa file "' + name + '" khỏi ' + targetLabel(target) + "?")) {
      return;
    }
    var url = "/api/delete?target=" + encodeURIComponent(target) + "&name=" + encodeURIComponent(name);
    fetch(url, { method: "POST" })
      .then(function (res) { return res.json(); })
      .then(function (data) {
        if (data && data.ok) {
          loadList();
        } else {
          alert((data && data.error) || "Không thể xóa file.");
        }
      })
      .catch(function () {
        alert("Lỗi kết nối khi xóa file.");
      });
  }

  function enqueueFiles(fileList) {
    if (!fileList || !fileList.length) return;
    for (var i = 0; i < fileList.length; i++) {
      var file = fileList[i];
      var itemEl = document.createElement("div");
      itemEl.className = "queue-item";

      var top = document.createElement("div");
      top.className = "queue-top";
      var nameEl = document.createElement("span");
      nameEl.className = "queue-name";
      nameEl.textContent = "[" + targetLabel(currentTarget) + "] " + file.name;
      var rightEl = document.createElement("div");
      rightEl.className = "queue-right";
      var statusEl = document.createElement("span");
      statusEl.className = "queue-status";
      statusEl.textContent = "Chờ gửi...";
      var retryBtn = document.createElement("button");
      retryBtn.type = "button";
      retryBtn.className = "retry-btn";
      retryBtn.textContent = "Thử lại";
      retryBtn.style.display = "none";
      rightEl.appendChild(statusEl);
      rightEl.appendChild(retryBtn);
      top.appendChild(nameEl);
      top.appendChild(rightEl);

      var bar = document.createElement("div");
      bar.className = "bar";
      var fill = document.createElement("div");
      bar.appendChild(fill);

      itemEl.appendChild(top);
      itemEl.appendChild(bar);
      queueEl.insertBefore(itemEl, queueEl.firstChild);

      var job = {
        file: file,
        target: currentTarget,
        overwrite: !!(overwriteChk && overwriteChk.checked),
        statusEl: statusEl,
        retryBtn: retryBtn,
        bar: bar,
        fill: fill
      };

      (function (j) {
        j.retryBtn.addEventListener("click", function () {
          j.retryBtn.style.display = "none";
          j.bar.className = "bar";
          j.fill.style.width = "0%";
          j.statusEl.className = "queue-status";
          j.statusEl.textContent = "Chờ gửi...";
          j.overwrite = !!(overwriteChk && overwriteChk.checked);
          pending.push(j);
          processNext();
        });
      })(job);

      pending.push(job);
    }
    processNext();
  }

  var DEFAULT_CHUNK_SIZE = 2 * 1024 * 1024;
  var MAX_CHUNK_RETRIES = 8;
  var CHUNK_TIMEOUT_MS = 45000;
  var META_TIMEOUT_MS = 15000;

  function formatSpeed(bytesPerSec) {
    if (!bytesPerSec || bytesPerSec <= 0) return "";
    if (bytesPerSec >= 1048576) return (bytesPerSec / 1048576).toFixed(1) + " MB/s";
    return Math.round(bytesPerSec / 1024) + " KB/s";
  }

  function xhrJson(method, url, timeoutMs, body, onProgress) {
    return new Promise(function (resolve) {
      var xhr = new XMLHttpRequest();
      var settled = false;
      function done(result) {
        if (settled) return;
        settled = true;
        resolve(result);
      }
      xhr.open(method, url, true);
      xhr.timeout = timeoutMs;
      if (body !== null && body !== undefined) {
        xhr.setRequestHeader("Content-Type", "application/octet-stream");
      }
      if (onProgress && xhr.upload) {
        xhr.upload.onprogress = onProgress;
      }
      xhr.onload = function () {
        var data = null;
        try { data = JSON.parse(xhr.responseText); } catch (err) {}
        done({ status: xhr.status, data: data, networkError: false });
      };
      xhr.onerror = function () {
        done({ status: 0, data: null, networkError: true });
      };
      xhr.ontimeout = function () {
        done({ status: 0, data: null, networkError: true, timeout: true });
      };
      xhr.send(body !== undefined ? body : null);
    });
  }

  function waitMs(ms) {
    return new Promise(function (resolve) { setTimeout(resolve, ms); });
  }

  function failJob(job, message, showRetry) {
    job.bar.className = "bar err";
    job.statusEl.className = "queue-status err";
    job.statusEl.textContent = message;
    if (showRetry && job.retryBtn) {
      job.retryBtn.style.display = "inline-block";
    }
  }

  function completeJob(job, savedName) {
    job.fill.style.width = "100%";
    job.bar.className = "bar ok";
    job.statusEl.className = "queue-status ok";
    if (job.retryBtn) job.retryBtn.style.display = "none";
    job.statusEl.textContent = (savedName && savedName !== job.file.name)
      ? ("Đã lưu: " + savedName)
      : "Đã gửi xong";
    loadList();
  }

  function processNext() {
    if (uploading || pending.length === 0) return;
    uploading = true;
    var job = pending.shift();
    uploadJob(job).then(function () {
      uploading = false;
      processNext();
    }, function () {
      failJob(job, "Lỗi không xác định", true);
      uploading = false;
      processNext();
    });
  }

  function uploadJob(job) {
    var file = job.file;
    var initUrl = "/api/upload/init?target=" + encodeURIComponent(job.target)
      + "&name=" + encodeURIComponent(file.name)
      + "&size=" + encodeURIComponent(String(file.size));
    if (job.overwrite) {
      initUrl += "&overwrite=1";
    }

    var sessionId = null;
    var chunkSize = DEFAULT_CHUNK_SIZE;
    var offset = 0;
    var total = file.size;
    var startTime = Date.now();
    var speedBaseBytes = 0;
    var lastSpeedStr = "";

    function updatePct(loadedBytes, suffix) {
      var pct = total > 0 ? Math.min(100, Math.round((loadedBytes / total) * 100)) : 100;
      job.fill.style.width = pct + "%";
      job.statusEl.textContent = pct + "%" + (suffix ? (" · " + suffix) : "");
      return pct;
    }

    function sendInit(attempt) {
      job.statusEl.textContent = attempt > 1
        ? ("Đang kết nối lại (" + attempt + "/3)...")
        : "Đang khởi tạo...";
      return xhrJson("POST", initUrl, META_TIMEOUT_MS, null).then(function (res) {
        if (res.status >= 200 && res.status < 300 && res.data && res.data.ok) {
          return { ok: true, data: res.data };
        }
        if ((res.networkError || res.status === 0 || res.status >= 500) && attempt < 3) {
          return waitMs(1000 * attempt).then(function () {
            return sendInit(attempt + 1);
          });
        }
        var errMsg = (res.data && res.data.error) || (res.networkError ? "Mất kết nối" : ("Lỗi " + res.status));
        return { ok: false, error: errMsg };
      });
    }

    function sendFinish(attempt) {
      job.statusEl.textContent = attempt > 1
        ? ("Đang hoàn tất (" + attempt + "/3)...")
        : "Đang hoàn tất...";
      var finUrl = "/api/upload/finish?id=" + encodeURIComponent(sessionId);
      return xhrJson("POST", finUrl, 30000, null).then(function (res) {
        if (res.status >= 200 && res.status < 300 && res.data && res.data.ok) {
          return { ok: true, data: res.data };
        }
        if ((res.networkError || res.status === 0 || res.status >= 500) && attempt < 3) {
          return waitMs(1200 * attempt).then(function () {
            return sendFinish(attempt + 1);
          });
        }
        var errMsg = (res.data && res.data.error) || (res.networkError ? "Mất kết nối khi hoàn tất" : ("Lỗi " + res.status));
        return { ok: false, error: errMsg };
      });
    }

    function sendNextChunk(retries) {
      if (offset >= total) {
        return sendFinish(1).then(function (finRes) {
          if (finRes.ok) {
            completeJob(job, finRes.data && finRes.data.name);
          } else {
            failJob(job, finRes.error, true);
          }
        });
      }

      var end = Math.min(total, offset + chunkSize);
      var blob = file.slice(offset, end);
      var chunkUrl = "/api/upload/chunk?id=" + encodeURIComponent(sessionId) + "&offset=" + offset;
      var chunkStart = Date.now();

      return xhrJson("POST", chunkUrl, CHUNK_TIMEOUT_MS, blob, function (e) {
        if (e.lengthComputable && e.total > 0) {
          var loaded = offset + Math.min(blob.size, e.loaded);
          var dt = (Date.now() - startTime) / 1000;
          if (dt > 0.4) {
            var sp = formatSpeed((loaded - speedBaseBytes) / dt);
            if (sp) lastSpeedStr = sp;
          }
          updatePct(loaded, lastSpeedStr);
        }
      }).then(function (res) {
        if (res.status >= 200 && res.status < 300 && res.data && res.data.ok) {
          var newOffset = (typeof res.data.received === "number") ? res.data.received : end;
          var cdt = (Date.now() - chunkStart) / 1000;
          if (cdt > 0.1) {
            lastSpeedStr = formatSpeed((end - offset) / cdt);
          }
          offset = newOffset;
          updatePct(offset, lastSpeedStr);
          return sendNextChunk(0);
        }

        if (res.status === 409 && res.data && typeof res.data.received === "number") {
          offset = res.data.received;
          updatePct(offset, "đang đồng bộ...");
          return sendNextChunk(0);
        }

        if (res.status === 404) {
          failJob(job, (res.data && res.data.error) || "Phiên gửi đã hết hạn", true);
          return;
        }

        if (res.status >= 400 && res.status < 500) {
          xhrJson("POST", "/api/upload/abort?id=" + encodeURIComponent(sessionId), 5000, null);
          failJob(job, (res.data && res.data.error) || ("Lỗi " + res.status), true);
          return;
        }

        var nextRetry = retries + 1;
        var pctNow = total > 0 ? Math.min(100, Math.round((offset / total) * 100)) : 0;
        if (nextRetry > MAX_CHUNK_RETRIES) {
          xhrJson("POST", "/api/upload/abort?id=" + encodeURIComponent(sessionId), 5000, null);
          failJob(job, "Mất kết nối ở " + pctNow + "%", true);
          return;
        }

        updatePct(offset, "đang nối lại (" + nextRetry + "/" + MAX_CHUNK_RETRIES + ")...");
        var delay = Math.min(5000, nextRetry * 1000);
        return waitMs(delay).then(function () {
          return xhrJson("GET", "/api/upload/status?id=" + encodeURIComponent(sessionId), META_TIMEOUT_MS, null);
        }).then(function (stRes) {
          if (stRes.status === 404) {
            failJob(job, "Phiên gửi đã hết hạn (Kindle đã dừng)", true);
            return;
          }
          if (stRes.status >= 200 && stRes.status < 300 && stRes.data && stRes.data.ok) {
            if (stRes.data.done) {
              completeJob(job, stRes.data.name);
              return;
            }
            if (typeof stRes.data.received === "number") {
              offset = stRes.data.received;
              startTime = Date.now();
              speedBaseBytes = offset;
            }
          }
          return sendNextChunk(nextRetry);
        });
      });
    }

    return sendInit(1).then(function (initRes) {
      if (!initRes.ok) {
        failJob(job, initRes.error, true);
        return;
      }
      if (initRes.data.done) {
        completeJob(job, initRes.data.name);
        return;
      }
      sessionId = initRes.data.id;
      if (typeof initRes.data.chunk_size === "number" && initRes.data.chunk_size > 0) {
        chunkSize = initRes.data.chunk_size;
      }
      offset = (typeof initRes.data.received === "number") ? initRes.data.received : 0;
      startTime = Date.now();
      speedBaseBytes = offset;
      updatePct(offset, "");
      return sendNextChunk(0);
    });
  }

  tabBe.addEventListener("click", function () { setTarget("be"); });
  tabBoMe.addEventListener("click", function () { setTarget("bome"); });
  refreshBtn.addEventListener("click", loadList);

  pickBtn.addEventListener("click", function (e) {
    e.stopPropagation();
    fileInput.value = "";
    fileInput.click();
  });
  dropzone.addEventListener("click", function () {
    fileInput.value = "";
    fileInput.click();
  });
  fileInput.addEventListener("change", function () {
    enqueueFiles(fileInput.files);
  });

  ["dragenter", "dragover"].forEach(function (ev) {
    dropzone.addEventListener(ev, function (e) {
      e.preventDefault();
      e.stopPropagation();
      dropzone.classList.add("dragover");
    });
  });
  ["dragleave", "drop"].forEach(function (ev) {
    dropzone.addEventListener(ev, function (e) {
      e.preventDefault();
      e.stopPropagation();
      dropzone.classList.remove("dragover");
    });
  });
  dropzone.addEventListener("drop", function (e) {
    if (e.dataTransfer && e.dataTransfer.files) {
      enqueueFiles(e.dataTransfer.files);
    }
  });

  loadList();
})();
</script>
</body>
</html>
]===]

return {
    HTML = HTML,
}
