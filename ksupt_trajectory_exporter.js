// KSUPT — экспорт полной траектории электробуса из ответа mnt.traffic4track
// Как использовать:
// 1. Откройте КСУПТ и DevTools -> Console.
// 2. Вставьте ВЕСЬ этот скрипт и нажмите Enter.
// 3. В КСУПТ выберите ТС и дату, затем нажмите «Отфильтровать».
// 4. Когда ответ загрузится, JSON автоматически скачается.
// 5. Если нужно скачать повторно: exportKsuptTrajectory().
//
// Настройки фильтра:
(() => {
  const TARGET_METHOD = "mnt.traffic4track";
  const TARGET_DATE = "2026-12-08"; // дата в формате YYYY-MM-DD
  const TARGET_TR_ID = "135863";   // ID ТС; можно оставить "" для любого

  if (window.__ksuptTrajectoryExporterInstalled) {
    console.warn("[КСУПТ] Перехватчик уже установлен. Запустите exportKsuptTrajectory() для повторного экспорта.");
    return;
  }
  window.__ksuptTrajectoryExporterInstalled = true;

  let lastExport = null;
  const exportedKeys = new Set();

  function parseRequestBody(body) {
    try {
      let params;
      if (typeof body === "string") {
        params = new URLSearchParams(body);
      } else if (body instanceof URLSearchParams) {
        params = body;
      } else if (body instanceof FormData) {
        params = new URLSearchParams();
        for (const [k, v] of body.entries()) params.append(k, String(v));
      } else {
        return null;
      }

      const method = params.get("m");
      const attrText = params.get("attr");
      if (method !== TARGET_METHOD || !attrText) return null;

      let attr;
      try { attr = JSON.parse(attrText); }
      catch (_) { return null; }

      return { method, attr };
    } catch (e) {
      return null;
    }
  }

  function findArray(value, path = "root", depth = 0) {
    if (Array.isArray(value)) {
      if (value.length && value.some(x => x && typeof x === "object" &&
          ("event_time" in x || "lat" in x || "lon" in x))) {
        return { records: value, path };
      }
      for (let i = 0; i < Math.min(value.length, 5); i++) {
        const found = findArray(value[i], path + "[" + i + "]", depth + 1);
        if (found) return found;
      }
    } else if (value && typeof value === "object" && depth < 8) {
      for (const [key, child] of Object.entries(value)) {
        const found = findArray(child, path + "." + key, depth + 1);
        if (found) return found;
      }
    }
    return null;
  }

  function download(data, filename) {
    const blob = new Blob([JSON.stringify(data, null, 2)], { type: "application/json;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 30000);
  }

  function processResponse(request, responseText, source) {
    try {
      const attr = request.attr || {};
      const date = String(attr.f_bgn_DT || "").slice(0, 10);
      const trId = String(attr.f_tr_id || "");
      if (date !== TARGET_DATE) return;
      if (TARGET_TR_ID && trId !== TARGET_TR_ID) return;

      const parsed = JSON.parse(responseText);
      const found = findArray(parsed);
      if (!found) {
        console.error("[КСУПТ] Ответ найден, но массив GPS-записей не распознан.", parsed);
        return;
      }

      const records = found.records;
      const key = [date, trId, records.length, records[0]?.event_time, records[records.length - 1]?.event_time].join("|");
      lastExport = {
        captured_at: new Date().toISOString(),
        source,
        request: { method: request.method, attr },
        array_path: found.path,
        count: records.length,
        valid_coordinates_count: records.filter(p =>
          p && p.location_valid !== false &&
          Number.isFinite(Number(p.lat)) && Number.isFinite(Number(p.lon)) &&
          Number(p.lat) !== 0 && Number(p.lon) !== 0
        ).length,
        first_record: records[0] || null,
        last_record: records[records.length - 1] || null,
        records
      };

      if (exportedKeys.has(key)) {
        console.info("[КСУПТ] Такой ответ уже экспортирован. При необходимости вызовите exportKsuptTrajectory().");
        return;
      }
      exportedKeys.add(key);

      const safeDate = date.replaceAll("-", "");
      const filename = "ksupt_trajectory_" + safeDate + "_tr" + trId + ".json";
      download(lastExport, filename);

      console.log("[КСУПТ] Траектория экспортирована:", {
        filename,
        records: records.length,
        valid_coordinates: lastExport.valid_coordinates_count,
        array_path: found.path,
        first: lastExport.first_record,
        last: lastExport.last_record
      });
    } catch (e) {
      console.error("[КСУПТ] Не удалось обработать ответ траектории:", e);
    }
  }

  // Перехват XMLHttpRequest — основной способ запросов КСУПТ.
  const originalOpen = XMLHttpRequest.prototype.open;
  const originalSend = XMLHttpRequest.prototype.send;

  XMLHttpRequest.prototype.open = function(method, url) {
    this.__ksuptUrl = String(url);
    this.__ksuptHttpMethod = method;
    return originalOpen.apply(this, arguments);
  };

  XMLHttpRequest.prototype.send = function(body) {
    const request = parseRequestBody(body);
    if (request && String(this.__ksuptUrl).includes("jofl.getRows.aws")) {
      this.addEventListener("load", () => {
        if (this.status >= 200 && this.status < 300) {
          let text = "";
          try {
            text = this.responseType === "json"
              ? JSON.stringify(this.response)
              : this.responseText;
          } catch (_) {}
          if (text) processResponse(request, text, "XMLHttpRequest");
        } else {
          console.warn("[КСУПТ] Запрос траектории завершился с HTTP", this.status);
        }
      });
      console.log("[КСУПТ] Найден запрос траектории:", request.attr);
    }
    return originalSend.apply(this, arguments);
  };

  // Резервный перехват fetch, если конкретная версия сайта использует fetch.
  const originalFetch = window.fetch;
  if (typeof originalFetch === "function") {
    window.fetch = function(input, init) {
      const body = init && init.body;
      const request = parseRequestBody(body);
      const url = typeof input === "string" ? input : (input && input.url) || "";
      const promise = originalFetch.apply(this, arguments);
      if (request && String(url).includes("jofl.getRows.aws")) {
        promise.then(response => {
          response.clone().text().then(text => {
            if (response.ok) processResponse(request, text, "fetch");
          }).catch(() => {});
        }).catch(() => {});
      }
      return promise;
    };
  }

  window.exportKsuptTrajectory = function() {
    if (!lastExport) {
      console.warn("[КСУПТ] Пока нет сохранённого ответа. Сначала выберите ТС и дату и нажмите «Отфильтровать».");
      return;
    }
    const date = String(lastExport.request.attr.f_bgn_DT || "").slice(0, 10).replaceAll("-", "");
    const trId = String(lastExport.request.attr.f_tr_id || "unknown");
    download(lastExport, "ksupt_trajectory_" + date + "_tr" + trId + ".json");
    console.log("[КСУПТ] Повторный экспорт:", lastExport.count, "записей.");
  };

  console.log(
    "[КСУПТ] Перехватчик установлен.\n" +
    "Теперь в интерфейсе выберите дату " + TARGET_DATE +
    " и ТС tr_id=" + (TARGET_TR_ID || "любое") +
    ", затем нажмите «Отфильтровать».\n" +
    "Файл JSON с полными GPS-точками скачается автоматически."
  );
})();