// REST API istemcisi (JWT Authorization + PostgreSQL hata mesaji ayristirma)
const api = {
    baseUrl: '/api',

    getToken() {
        return localStorage.getItem('otel_token');
    },

    getUser() {
        try {
            return JSON.parse(localStorage.getItem('otel_user') || 'null');
        } catch {
            return null;
        }
    },

    setSession(authResponse) {
        localStorage.setItem('otel_token', authResponse.token);
        localStorage.setItem('otel_user', JSON.stringify(authResponse));
    },

    clearSession() {
        localStorage.removeItem('otel_token');
        localStorage.removeItem('otel_user');
    },

    async request(path, options = {}) {
        const method = options.method || 'GET';
        let parsedBody = null;
        if (options.body) {
            try { parsedBody = JSON.parse(options.body); } catch {}
        }

        if (typeof previewMock !== 'undefined' && previewMock.active) {
            return previewMock.handle(method, path, parsedBody);
        }

        const headers = Object.assign({ 'Content-Type': 'application/json' }, options.headers || {});
        const token = this.getToken();
        if (token) {
            headers['Authorization'] = 'Bearer ' + token;
        }

        let res;
        try {
            res = await fetch(this.baseUrl + path, {
                ...options,
                headers
            });
        } catch (networkErr) {
            if (typeof previewMock !== 'undefined') {
                previewMock.enableBanner();
                return previewMock.handle(method, path, parsedBody);
            }
            throw networkErr;
        }

        if (res.status === 204) {
            return null;
        }

        const text = await res.text();
        // Statik onizleme sunucusu (jwebserver vb.) /api/* icin 404/501 HTML donerse onizleme modunu ac
        if (!res.ok && (res.status === 404 || res.status === 405 || res.status === 501) && text.trim().startsWith('<') && typeof previewMock !== 'undefined') {
            previewMock.enableBanner();
            return previewMock.handle(method, path, parsedBody);
        }
        let data = null;
        try {
            data = text ? JSON.parse(text) : null;
        } catch {
            data = { message: text };
        }

        if (!res.ok) {
            const msg = (data && data.message) ? data.message : `İstek başarısız (${res.status})`;
            const err = new Error(msg);
            err.status = res.status;
            err.code = data && data.error ? data.error : '';
            throw err;
        }
        return data;
    },

    get(path) { return this.request(path, { method: 'GET' }); },
    post(path, body) { return this.request(path, { method: 'POST', body: JSON.stringify(body) }); },
    put(path, body) { return this.request(path, { method: 'PUT', body: body !== undefined ? JSON.stringify(body) : '{}' }); },
    del(path) { return this.request(path, { method: 'DELETE' }); }
};
