const app = {
    roomTypes: [],
    services: [],
    staffList: [],
    allRooms: [],
    allGuests: [],
    lastSearch: { checkIn: '', checkOut: '' },
    lastChartData: null,
    lastRoomTypeRevenue: null,

    init() {
        // Varsayilan arama tarihleri: yarin -> 3 gun sonra
        const today = new Date();
        const tomorrow = new Date(today); tomorrow.setDate(today.getDate() + 1);
        const end = new Date(today); end.setDate(today.getDate() + 4);
        document.getElementById('searchCheckIn').value = this.isoDate(tomorrow);
        document.getElementById('searchCheckOut').value = this.isoDate(end);

        document.getElementById('reportYear').value = today.getFullYear();
        document.getElementById('reportMonth').value = today.getMonth() + 1;

        this.updateAuthUI();
        this.loadRoomTypesOverview();

        window.addEventListener('resize', () => {
            if (document.getElementById('view-admin').classList.contains('active') && this.lastChartData) {
                charts.drawLineChart('occupancyChart', this.lastChartData, 'doluluk_orani_yuzde', '#2563eb', '%');
                charts.drawBarChart('revenueChart', this.lastChartData, 'toplam_tahsilat_geliri', '#b8862d');
                if (this.lastRoomTypeRevenue) charts.drawHorizontalBars('roomTypeChart', this.lastRoomTypeRevenue);
            }
        });
    },

    isoDate(d) {
        const off = d.getTimezoneOffset();
        const local = new Date(d.getTime() - off * 60000);
        return local.toISOString().slice(0, 10);
    },

    fmtMoney(v) {
        return Number(v || 0).toLocaleString('tr-TR', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) + ' TL';
    },

    fmtDateTime(v) {
        if (!v) return '-';
        return String(v).replace('T', ' ').slice(0, 16);
    },

    esc(s) {
        return String(s ?? '').replace(/[&<>"']/g, m => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[m]));
    },

    jsonArg(obj) {
        return JSON.stringify(obj).replace(/'/g, '&#39;').replace(/</g, '&lt;');
    },

    badge(status) {
        const map = {
            BOS: 'badge-success', ONAYLANDI: 'badge-success', TAMAMLANDI: 'badge-success', GONDERILDI: 'badge-success',
            DOLU: 'badge-info', AKTIF: 'badge-info', GIRIS_YAPILDI: 'badge-info', MISAFIR: 'badge-info', KAYDEDILDI: 'badge-info', BUGUN_GIRIS: 'badge-info',
            TEMIZLIKTE: 'badge-warn', BEKLEMEDE: 'badge-warn', RESEPSIYON: 'badge-warn', BUGUN_CIKIS: 'badge-warn', PLANLANDI: 'badge-warn',
            IPTAL: 'badge-danger', BAKIMDA: 'badge-danger', HATA: 'badge-danger', DELETE: 'badge-danger',
            YONETICI: 'badge-gold', INSERT: 'badge-success', UPDATE: 'badge-warn', KONAKLIYOR: 'badge-info',
            CIKIS_YAPTI: 'badge-success', GIRIS_YAPTI: 'badge-info'
        };
        return `<span class="badge ${map[status] || 'badge-info'}">${this.esc(status || '-')}</span>`;
    },

    toast(message, type = 'info') {
        const el = document.createElement('div');
        el.className = `toast ${type}`;
        el.textContent = message;
        document.getElementById('toastContainer').appendChild(el);
        setTimeout(() => el.remove(), 4800);
    },

    openModal(title, html) {
        document.getElementById('modalTitle').textContent = title;
        document.getElementById('modalBody').innerHTML = html;
        document.getElementById('modalOverlay').classList.add('open');
    },

    closeModal() {
        document.getElementById('modalOverlay').classList.remove('open');
    },

    // ================= AUTH =================
    updateAuthUI() {
        const user = api.getUser();
        const authArea = document.getElementById('authArea');
        document.querySelectorAll('.auth-only').forEach(link => {
            const roles = (link.dataset.roles || '').split(',');
            link.style.display = user && roles.includes(user.rol) ? '' : 'none';
        });

        if (user) {
            authArea.innerHTML = `
                <div class="user-chip">
                    <span>${this.esc(user.adSoyad)}</span>
                    <span class="role-pill">${this.esc(user.rol)}</span>
                </div>
                <button class="btn btn-ghost btn-sm" onclick="app.logout()">Çıkış</button>
            `;
        } else {
            authArea.innerHTML = `
                <button class="btn btn-ghost" onclick="app.openAuthModal('login')">Giriş Yap</button>
                <button class="btn btn-gold" onclick="app.openAuthModal('register')">Kayıt Ol</button>
            `;
        }
    },

    openAuthModal(mode = 'login') {
        if (mode === 'login') {
            this.openModal('Sisteme Giriş Yap', `
                <form onsubmit="app.handleLogin(event)">
                    <label>E-posta <input type="email" id="loginEmail" required placeholder="ornek@otel.com"></label>
                    <label>Şifre <input type="password" id="loginPass" required placeholder="••••••"></label>
                    <button type="submit" class="btn btn-gold btn-block btn-lg">Giriş Yap</button>
                </form>
                <div style="margin-top:14px; text-align:center;" class="small muted">
                    Hesabınız yok mu? <a href="#" onclick="app.openAuthModal('register'); return false;">Kayıt Olun</a>
                </div>
                <hr style="border:none;border-top:1px solid #e2e8f0;margin:16px 0;">
                <div class="small muted" style="margin-bottom:8px;">Hızlı Demo Girişi (Şifre: 123456):</div>
                <div class="btn-group">
                    <button class="btn btn-outline btn-sm" onclick="app.quickLogin('misafir@otel.com','123456')">Misafir</button>
                    <button class="btn btn-outline btn-sm" onclick="app.quickLogin('resepsiyon@otel.com','123456')">Resepsiyon</button>
                    <button class="btn btn-outline btn-sm" onclick="app.quickLogin('yonetici@otel.com','123456')">Yönetici</button>
                </div>
            `);
        } else {
            this.openModal('Yeni Misafir Kaydı', `
                <form onsubmit="app.handleRegister(event)">
                    <div class="form-row">
                        <label>Ad <input id="regAd" required></label>
                        <label>Soyad <input id="regSoyad" required></label>
                    </div>
                    <label>E-posta <input type="email" id="regEmail" required></label>
                    <div class="form-row">
                        <label>Şifre (en az 6 karakter) <input type="password" id="regPass" minlength="6" required></label>
                        <label>Telefon <input id="regTel" placeholder="05xx xxx xx xx"></label>
                    </div>
                    <div class="form-row">
                        <label>TC Kimlik (opsiyonel) <input id="regTc" maxlength="11"></label>
                        <label>Doğum Tarihi <input type="date" id="regDob"></label>
                    </div>
                    <label>Adres <input id="regAdres" placeholder="İlçe, Şehir"></label>
                    <button type="submit" class="btn btn-gold btn-block btn-lg">Kayıt Ol ve Giriş Yap</button>
                </form>
            `);
        }
    },

    async handleLogin(e) {
        e.preventDefault();
        try {
            const auth = await api.post('/auth/login', {
                ePosta: document.getElementById('loginEmail').value,
                sifre: document.getElementById('loginPass').value
            });
            this.finishLogin(auth);
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async quickLogin(ePosta, sifre) {
        try {
            const auth = await api.post('/auth/login', { ePosta, sifre });
            this.finishLogin(auth);
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async handleRegister(e) {
        e.preventDefault();
        try {
            const auth = await api.post('/auth/register', {
                ad: document.getElementById('regAd').value,
                soyad: document.getElementById('regSoyad').value,
                ePosta: document.getElementById('regEmail').value,
                sifre: document.getElementById('regPass').value,
                telefon: document.getElementById('regTel').value,
                tcKimlik: document.getElementById('regTc').value,
                dogumTarihi: document.getElementById('regDob').value || null,
                adres: document.getElementById('regAdres').value
            });
            this.finishLogin(auth);
            this.toast('Kaydınız oluşturuldu! Hoş geldiniz e-postanız gönderildi.', 'success');
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    finishLogin(auth) {
        api.setSession(auth);
        this.closeModal();
        this.updateAuthUI();
        this.toast(`Hoş geldiniz, ${auth.adSoyad} (${auth.rol})`, 'success');
        if (auth.rol === 'YONETICI') this.switchView('admin');
        else if (auth.rol === 'RESEPSIYON') this.switchView('reception');
        else this.switchView('guest');
    },

    logout() {
        api.clearSession();
        this.updateAuthUI();
        this.switchView('home');
        this.toast('Oturum kapatıldı.');
    },

    // ================= NAVİGASYON =================
    goHome() { this.switchView('home'); },

    switchView(name) {
        document.querySelectorAll('.view').forEach(v => v.classList.remove('active'));
        document.getElementById('view-' + name).classList.add('active');
        document.querySelectorAll('.nav-link').forEach(l => l.classList.toggle('active', l.dataset.view === name));
        window.scrollTo({ top: 0, behavior: 'smooth' });

        if (name === 'guest') this.loadGuest();
        if (name === 'reception') this.loadReception();
        if (name === 'admin') this.loadAdmin();
    },

    setTab(prefix, tabName, btn) {
        const section = btn.closest('.view');
        section.querySelectorAll('.tab').forEach(t => t.classList.remove('active'));
        btn.classList.add('active');
        section.querySelectorAll('.tab-panel').forEach(p => p.classList.remove('active'));
        document.getElementById(`${prefix}-tab-${tabName}`).classList.add('active');
    },

    setGuestTab(tab, btn) { this.setTab('guest', tab, btn); },
    setReceptionTab(tab, btn) { this.setTab('reception', tab, btn); },
    setAdminTab(tab, btn) {
        this.setTab('admin', tab, btn);
        if (tab === 'reports' && this.lastChartData) {
            setTimeout(() => {
                charts.drawLineChart('occupancyChart', this.lastChartData, 'doluluk_orani_yuzde', '#2563eb', '%');
                charts.drawBarChart('revenueChart', this.lastChartData, 'toplam_tahsilat_geliri', '#b8862d');
                if (this.lastRoomTypeRevenue) charts.drawHorizontalBars('roomTypeChart', this.lastRoomTypeRevenue);
            }, 30);
        }
        if (tab === 'logs') this.loadAdminLogs();
    },

    // ================= ANA SAYFA / ODA ARAMA (SP1) =================
    async loadRoomTypesOverview() {
        document.getElementById('resetSearchBtn').style.display = 'none';
        document.getElementById('searchResultsTitle').textContent = 'Oda Tiplerimiz';
        document.getElementById('searchResultsSubtitle').textContent = 'Tarih seçerek gecelik sezon fiyatlarıyla müsait odaları anında görebilirsiniz.';
        try {
            this.roomTypes = await api.get('/oda-tipleri');
            const select = document.getElementById('searchRoomType');
            select.innerHTML = '<option value="">Tüm Oda Tipleri</option>' +
                this.roomTypes.map(t => `<option value="${t.odaTipiId}">${this.esc(t.tipAdi)} (${t.kapasite} Kişilik)</option>`).join('');

            const grid = document.getElementById('searchResultsGrid');
            grid.innerHTML = this.roomTypes.map(t => `
                <article class="room-card">
                    <div class="room-visual tier-${t.odaTipiId}">
                        <span class="room-tag">${t.kapasite} KİŞİYE KADAR</span>
                        <div class="room-no">${this.esc(t.tipAdi)}</div>
                    </div>
                    <div class="room-body">
                        <p class="muted small" style="margin-top:0">${this.esc(t.aciklama || 'Konforlu konaklama deneyimi.')}</p>
                        <div class="room-footer">
                            <span class="small muted">Sezona göre değişken fiyat</span>
                            <button class="btn btn-outline btn-sm" onclick="app.filterByType(${t.odaTipiId})">Müsaitliğe Bak</button>
                        </div>
                    </div>
                </article>
            `).join('');
        } catch (err) {
            document.getElementById('searchResultsGrid').innerHTML =
                `<div class="empty-state">Backend bağlantısı kurulamadı. Spring Boot & PostgreSQL çalıştığından emin olun.<br><small>${this.esc(err.message)}</small></div>`;
        }
    },

    filterByType(typeId) {
        document.getElementById('searchRoomType').value = String(typeId);
        this.searchRooms(new Event('submit'));
    },

    async searchRooms(e) {
        if (e && e.preventDefault) e.preventDefault();
        const checkIn = document.getElementById('searchCheckIn').value;
        const checkOut = document.getElementById('searchCheckOut').value;
        const typeId = document.getElementById('searchRoomType').value;

        try {
            const url = `/odalar/musait?girisTarihi=${checkIn}&cikisTarihi=${checkOut}${typeId ? '&odaTipiId=' + typeId : ''}`;
            const rows = await api.get(url);
            this.lastSearch = { checkIn, checkOut };

            document.getElementById('resetSearchBtn').style.display = '';
            document.getElementById('searchResultsTitle').textContent = `${rows.length} Müsait Oda Bulundu`;
            document.getElementById('searchResultsSubtitle').innerHTML =
                `${checkIn} → ${checkOut} aralığı için <code>sp_musait_odalari_getir</code> çıktısı (sezon fiyatları dahil).`;

            const grid = document.getElementById('searchResultsGrid');
            if (!rows.length) {
                grid.innerHTML = `<div class="empty-state">Seçilen tarih aralığında müsait oda bulunamadı. Farklı tarih veya oda tipi deneyiniz.</div>`;
                return;
            }
            grid.innerHTML = rows.map(r => `
                <article class="room-card">
                    <div class="room-visual tier-${r.oda_tipi_id}">
                        <span class="room-tag">Oda ${this.esc(r.oda_numarasi)} • ${r.kat}. Kat</span>
                        <div class="room-no">${this.esc(r.tip_adi)}</div>
                    </div>
                    <div class="room-body">
                        <div class="room-meta">Kapasite: <strong>${r.kapasite}</strong> kişi • Süre: <strong>${r.gece_sayisi}</strong> gece • Durum: ${this.badge(r.guncel_oda_durumu)}</div>
                        <p class="muted small" style="margin-top:0">${this.esc(r.aciklama || '')}</p>
                        <div class="room-footer">
                            <div class="price">${this.fmtMoney(r.donem_toplam_oda_tutari)}<small>${r.gece_sayisi} gece sezon toplamı</small></div>
                            <button class="btn btn-gold btn-sm" onclick='app.openBookModal(${this.jsonArg(r)})'>Rezerve Et</button>
                        </div>
                    </div>
                </article>
            `).join('');
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    openBookModal(room) {
        const user = api.getUser();
        if (!user) {
            this.toast('Rezervasyon yapmak için önce giriş yapınız.', 'warn');
            this.openAuthModal('login');
            return;
        }
        const { checkIn, checkOut } = this.lastSearch;
        this.openModal(`Oda ${room.oda_numarasi} — Rezervasyon Onayı`, `
            <div class="alert alert-info">
                <strong>${this.esc(room.tip_adi)}</strong> • ${checkIn} → ${checkOut} (${room.gece_sayisi} gece)<br>
                Sezon Fiyat Toplamı: <strong>${this.fmtMoney(room.donem_toplam_oda_tutari)}</strong>
            </div>
            <form onsubmit="app.confirmBooking(event, ${room.oda_id})">
                <div class="form-row">
                    <label>Giriş Tarihi <input type="date" id="bookIn" value="${checkIn}" required></label>
                    <label>Çıkış Tarihi <input type="date" id="bookOut" value="${checkOut}" required></label>
                </div>
                <label>Kişi Sayısı (maks. ${room.kapasite}) <input type="number" id="bookGuests" min="1" max="${room.kapasite}" value="1" required></label>
                <label>Özel Notlar <textarea id="bookNote" rows="2" placeholder="Erken giriş, yüksek kat vb."></textarea></label>
                <p class="small muted">Not: Tarihler çakışırsa PostgreSQL <code>trg_rezervasyon_cakisma_kontrol</code> trigger'ı işlemi veritabanında engelleyecektir.</p>
                <button type="submit" class="btn btn-gold btn-block btn-lg">Rezervasyonu Tamamla</button>
            </form>
        `);
    },

    async confirmBooking(e, odaId) {
        e.preventDefault();
        try {
            const rez = await api.post('/rezervasyonlar', {
                odaId,
                girisTarihi: document.getElementById('bookIn').value,
                cikisTarihi: document.getElementById('bookOut').value,
                kisiSayisi: Number(document.getElementById('bookGuests').value),
                notlar: document.getElementById('bookNote').value
            });
            this.closeModal();
            this.toast(`Rezervasyon #${rez.rezervasyonId} onaylandı! Tutar: ${this.fmtMoney(rez.toplamTutar)}`, 'success');
            this.switchView('guest');
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    // ================= MİSAFİR PANELİ =================
    async loadGuest() {
        try {
            const [rezList, stays, notifs] = await Promise.all([
                api.get('/rezervasyonlar/benim'),
                api.get('/konaklamalar/benim'),
                api.get('/bildirimler/benim')
            ]);

            document.getElementById('guestReservationsBody').innerHTML = rezList.length
                ? rezList.map(r => `
                    <tr>
                        <td>#${r.rezervasyonId}</td>
                        <td><strong>${this.esc(r.oda?.odaNumarasi)}</strong></td>
                        <td>${this.esc(r.oda?.odaTipi?.tipAdi)}</td>
                        <td>${r.girisTarihi}</td>
                        <td>${r.cikisTarihi}</td>
                        <td>${r.kisiSayisi}</td>
                        <td>${this.fmtMoney(r.toplamTutar)}</td>
                        <td>${this.badge(r.durum)}</td>
                        <td>${['BEKLEMEDE', 'ONAYLANDI'].includes(r.durum)
                            ? `<button class="btn btn-danger btn-sm" onclick="app.cancelReservation(${r.rezervasyonId})">İptal Et</button>`
                            : '-'}</td>
                    </tr>`).join('')
                : `<tr><td colspan="9" class="empty-state">Henüz rezervasyonunuz bulunmuyor.</td></tr>`;

            document.getElementById('guestStaysBody').innerHTML = stays.length
                ? stays.map(k => `
                    <tr>
                        <td>#${k.konaklamaId}</td>
                        <td><strong>${this.esc(k.rezervasyon?.oda?.odaNumarasi)}</strong> (${this.esc(k.rezervasyon?.oda?.odaTipi?.tipAdi)})</td>
                        <td>${this.fmtDateTime(k.gercekGirisTarihi)}</td>
                        <td>${this.fmtDateTime(k.gercekCikisTarihi)}</td>
                        <td>${this.fmtMoney(k.toplamTutar)}</td>
                        <td>${this.badge(k.durum)}</td>
                    </tr>`).join('')
                : `<tr><td colspan="6" class="empty-state">Geçmiş veya aktif konaklamanız bulunmuyor.</td></tr>`;

            document.getElementById('guestNotificationsBody').innerHTML = notifs.length
                ? notifs.map(n => `
                    <tr>
                        <td>${this.fmtDateTime(n.gonderimTarihi)}</td>
                        <td><strong>${this.esc(n.konu)}</strong></td>
                        <td>${this.esc(n.icerik)}</td>
                        <td>${this.badge(n.durum)}</td>
                    </tr>`).join('')
                : `<tr><td colspan="4" class="empty-state">Bildirim kaydı yok.</td></tr>`;
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async cancelReservation(id) {
        if (!confirm(`Rezervasyon #${id} iptal edilsin mi?`)) return;
        try {
            await api.put(`/rezervasyonlar/${id}/iptal`);
            this.toast(`Rezervasyon #${id} iptal edildi (IslemLog güncellendi).`, 'success');
            this.loadGuest();
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    // ================= RESEPSİYON PANELİ =================
    async loadReception() {
        try {
            const [todayRows, activeStays, roomViews, payments, services, staff] = await Promise.all([
                api.get('/resepsiyon/bugun-giris-cikis'),
                api.get('/konaklamalar?durum=AKTIF'),
                api.get('/resepsiyon/oda-durumlari'),
                api.get('/odemeler'),
                api.get('/ek-hizmetler'),
                api.get('/personel')
            ]);
            this.services = services;
            this.staffList = staff;

            const bosCount = roomViews.filter(r => r.guncel_durum === 'BOS').length;
            const doluCount = roomViews.filter(r => r.guncel_durum === 'DOLU').length;
            const temizCount = roomViews.filter(r => r.guncel_durum === 'TEMIZLIKTE').length;

            document.getElementById('receptionKpis').innerHTML = `
                <div class="kpi-card green"><div class="kpi-label">Boş Oda</div><div class="kpi-value">${bosCount}</div></div>
                <div class="kpi-card blue"><div class="kpi-label">Dolu Oda</div><div class="kpi-value">${doluCount}</div></div>
                <div class="kpi-card amber"><div class="kpi-label">Temizlikte</div><div class="kpi-value">${temizCount}</div></div>
                <div class="kpi-card"><div class="kpi-label">Bugün Hareket / Aktif</div><div class="kpi-value">${todayRows.length}</div></div>
            `;

            document.getElementById('receptionTodayBody').innerHTML = todayRows.length
                ? todayRows.map(r => `
                    <tr>
                        <td>${this.badge(r.hareket_tipi)}</td>
                        <td><strong>${this.esc(r.oda_numarasi)}</strong><br><small class="muted">${this.esc(r.oda_tipi)}</small></td>
                        <td>${this.esc(r.misafir_ad_soyad)}<br><small class="muted">${this.esc(r.misafir_eposta)}</small></td>
                        <td>${this.esc(r.misafir_telefon || '-')}</td>
                        <td>${r.giris_tarihi} → ${r.cikis_tarihi}</td>
                        <td>${this.fmtMoney(r.guncel_tutar)}</td>
                        <td>${this.badge(r.rezervasyon_durumu)}</td>
                        <td>
                            ${['BEKLEMEDE', 'ONAYLANDI'].includes(r.rezervasyon_durumu)
                                ? `<button class="btn btn-success btn-sm" onclick="app.doCheckIn(${r.rezervasyon_id})">Check-in</button>`
                                : (r.konaklama_durumu === 'AKTIF'
                                    ? `<button class="btn btn-primary btn-sm" onclick="app.openCheckOutModal(${r.konaklama_id})">Check-out</button>`
                                    : '-')}
                        </td>
                    </tr>`).join('')
                : `<tr><td colspan="8" class="empty-state">Bugün için giriş/çıkış kaydı yok.</td></tr>`;

            document.getElementById('receptionStaysBody').innerHTML = activeStays.length
                ? activeStays.map(k => `
                    <tr>
                        <td>#${k.konaklamaId}</td>
                        <td><strong>${this.esc(k.rezervasyon?.oda?.odaNumarasi)}</strong></td>
                        <td>${this.esc(k.rezervasyon?.misafir?.kullanici?.ad)} ${this.esc(k.rezervasyon?.misafir?.kullanici?.soyad)}</td>
                        <td>${k.rezervasyon?.girisTarihi} → ${k.rezervasyon?.cikisTarihi}</td>
                        <td>${this.fmtDateTime(k.gercekGirisTarihi)}</td>
                        <td><strong>${this.fmtMoney(k.toplamTutar)}</strong></td>
                        <td>
                            <div class="btn-group">
                                <button class="btn btn-outline btn-sm" onclick="app.openAddServiceModal(${k.konaklamaId})">+ Ek Hizmet</button>
                                <button class="btn btn-primary btn-sm" onclick="app.openCheckOutModal(${k.konaklamaId})">Check-out</button>
                            </div>
                        </td>
                    </tr>`).join('')
                : `<tr><td colspan="7" class="empty-state">Şu an aktif konaklama bulunmuyor.</td></tr>`;

            document.getElementById('receptionRoomBoard').innerHTML = roomViews.map(r => `
                <div class="room-tile ${this.esc(r.guncel_durum)}">
                    <div class="room-tile-head">
                        <strong>Oda ${this.esc(r.oda_numarasi)}</strong>
                        ${this.badge(r.guncel_durum)}
                    </div>
                    <p>${this.esc(r.oda_tipi)} • ${r.kat}. Kat</p>
                    ${r.aktif_misafir_ad_soyad ? `<p><strong>Misafir:</strong> ${this.esc(r.aktif_misafir_ad_soyad)}</p>` : ''}
                    <p><strong>Son Temizlik:</strong> ${r.son_temizlik_tarihi ? this.fmtDateTime(r.son_temizlik_tarihi) : 'Kayıt yok'}</p>
                    <p class="muted">${this.esc(r.son_temizleyen_personel || '')}</p>
                    ${r.guncel_durum === 'TEMIZLIKTE'
                        ? `<button class="btn btn-success btn-sm btn-block" style="margin-top:8px;" onclick="app.markRoomCleaned(${r.oda_id}, '${this.esc(r.oda_numarasi)}')">Temizliği Tamamla</button>`
                        : ''}
                </div>
            `).join('');

            document.getElementById('receptionPaymentsBody').innerHTML = payments.slice(0, 60).map(p => `
                <tr>
                    <td>#${p.odemeId}</td>
                    <td>#${p.konaklama?.konaklamaId}</td>
                    <td>${this.esc(p.konaklama?.rezervasyon?.oda?.odaNumarasi)}</td>
                    <td><strong>${this.fmtMoney(p.tutar)}</strong></td>
                    <td>${this.badge(p.odemeTipi)}</td>
                    <td>${this.fmtDateTime(p.odemeTarihi)}</td>
                    <td>${this.esc(p.aciklama || '-')}</td>
                </tr>`).join('');
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async doCheckIn(rezervasyonId) {
        try {
            const k = await api.post('/konaklamalar/checkin', { rezervasyonId });
            this.toast(`Check-in tamamlandı (#${k.konaklamaId}). Trigger odayı DOLU yaptı!`, 'success');
            this.loadReception();
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async markRoomCleaned(odaId, odaNo) {
        const temizlikPersonel = this.staffList.find(p => p.departman === 'Temizlik') || this.staffList[0];
        if (!temizlikPersonel) {
            this.toast('Sistemde personel kaydı bulunamadı.', 'error');
            return;
        }
        try {
            await api.post('/temizlik', {
                odaId,
                personelId: temizlikPersonel.personelId,
                durum: 'TAMAMLANDI',
                notlar: 'Resepsiyon onaylı oda temizliği tamamlandı.'
            });
            this.toast(`Oda ${odaNo} temizlendi ve Trigger ile BOS durumuna getirildi!`, 'success');
            this.loadReception();
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async openAddServiceModal(konaklamaId) {
        const activeServices = this.services.filter(s => s.aktif);
        this.openModal(`Konaklama #${konaklamaId} — Ek Hizmet Ekle`, `
            <form onsubmit="app.submitAddService(event, ${konaklamaId})">
                <label>Ek Hizmet
                    <select id="srvId" required>
                        ${activeServices.map(s => `<option value="${s.ekHizmetId}">${this.esc(s.hizmetAdi)} (${this.fmtMoney(s.birimFiyat)})</option>`).join('')}
                    </select>
                </label>
                <label>Adet <input type="number" id="srvQty" min="1" value="1" required></label>
                <p class="small muted">Ekledikten sonra <code>sp_konaklama_toplam_tutar_hesapla</code> toplam tutarı günceller.</p>
                <button type="submit" class="btn btn-gold btn-block">Hizmeti Ekle</button>
            </form>
        `);
    },

    async submitAddService(e, konaklamaId) {
        e.preventDefault();
        try {
            const res = await api.post(`/konaklamalar/${konaklamaId}/hizmetler`, {
                ekHizmetId: Number(document.getElementById('srvId').value),
                adet: Number(document.getElementById('srvQty').value)
            });
            this.closeModal();
            this.toast(`Ek hizmet eklendi. Yeni toplam (SP2): ${this.fmtMoney(res.yeniToplamTutar)}`, 'success');
            this.loadReception();
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async openCheckOutModal(konaklamaId) {
        try {
            const detail = await api.get(`/konaklamalar/${konaklamaId}`);
            const k = detail.konaklama;
            const hizmetHtml = detail.hizmetler.length
                ? detail.hizmetler.map(h => `<li>${this.esc(h.ekHizmet.hizmetAdi)} × ${h.adet} = <strong>${this.fmtMoney(h.birimFiyat * h.adet)}</strong></li>`).join('')
                : '<li class="muted">Ek hizmet yok</li>';

            this.openModal(`Check-out (TRANSACTION) — Oda ${k.rezervasyon.oda.odaNumarasi}`, `
                <div class="alert alert-info">
                    <strong>Misafir:</strong> ${this.esc(k.rezervasyon.misafir.kullanici.ad)} ${this.esc(k.rezervasyon.misafir.kullanici.soyad)}<br>
                    <strong>Hesaplanan Toplam (SP2):</strong> ${this.fmtMoney(detail.hesaplananToplam)}<br>
                    <strong>Önceki Ödemeler:</strong> ${this.fmtMoney(detail.odenenToplam)}<br>
                    <strong>Tahsil Edilecek Kalan:</strong> <strong style="font-size:1.1rem;">${this.fmtMoney(detail.kalanTutar)}</strong>
                </div>
                <div class="small" style="margin-bottom:12px;">
                    <strong>Ek Hizmetler:</strong>
                    <ul style="margin:6px 0 0 18px;padding:0;">${hizmetHtml}</ul>
                </div>
                <form onsubmit="app.submitCheckOut(event, ${konaklamaId})">
                    <label>Ödeme Tipi
                        <select id="coPayType" required>
                            <option value="KREDI_KARTI">Kredi Kartı</option>
                            <option value="NAKIT">Nakit</option>
                            <option value="HAVALE">Havale / EFT</option>
                            <option value="ONLINE">Online Ödeme</option>
                        </select>
                    </label>
                    <label>Açıklama <input id="coNote" value="Check-out kapanış tahsilatı"></label>
                    <label class="checkbox-card">
                        <input type="checkbox" id="coSimulateError">
                        <span><strong>ROLLBACK Testi (Hata Simülasyonu):</strong> İşaretlenirse ödeme adımından sonra hata fırlatılır; konaklama kapatma, oda durumu ve ödeme kaydının tamamı PostgreSQL tarafından geri alınır!</span>
                    </label>
                    <button type="submit" class="btn btn-gold btn-block btn-lg">Check-out İşlemini Başlat</button>
                </form>
            `);
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async submitCheckOut(e, konaklamaId) {
        e.preventDefault();
        try {
            const res = await api.post(`/konaklamalar/${konaklamaId}/checkout`, {
                odemeTipi: document.getElementById('coPayType').value,
                aciklama: document.getElementById('coNote').value,
                simulateError: document.getElementById('coSimulateError').checked
            });
            this.closeModal();
            this.toast(`Check-out tamamlandı! Tahsilat: ${this.fmtMoney(res.tahsilEdilenKalan)}. Oda TEMIZLIKTE yapıldı.`, 'success');
            this.loadReception();
        } catch (err) {
            this.toast(err.message, 'error');
            this.loadReception();
        }
    },

    async openPaymentModal() {
        const stays = await api.get('/konaklamalar?durum=AKTIF');
        if (!stays.length) return this.toast('Aktif konaklama bulunmuyor.', 'warn');
        this.openModal('Ara Ödeme Kaydet', `
            <form onsubmit="app.submitPayment(event)">
                <label>Konaklama
                    <select id="payStayId">${stays.map(k => `<option value="${k.konaklamaId}">#${k.konaklamaId} — Oda ${this.esc(k.rezervasyon.oda.odaNumarasi)} (${this.esc(k.rezervasyon.misafir.kullanici.ad)} ${this.esc(k.rezervasyon.misafir.kullanici.soyad)})</option>`).join('')}</select>
                </label>
                <div class="form-row">
                    <label>Tutar (TL) <input type="number" step="0.01" min="0.01" id="payAmount" required></label>
                    <label>Ödeme Tipi
                        <select id="payType"><option value="KREDI_KARTI">Kredi Kartı</option><option value="NAKIT">Nakit</option><option value="HAVALE">Havale</option><option value="ONLINE">Online</option></select>
                    </label>
                </div>
                <label>Açıklama <input id="payNote" placeholder="Ara ödeme / depozito"></label>
                <button type="submit" class="btn btn-gold btn-block">Ödemeyi Kaydet</button>
            </form>
        `);
    },

    async submitPayment(e) {
        e.preventDefault();
        try {
            await api.post('/odemeler', {
                konaklamaId: Number(document.getElementById('payStayId').value),
                tutar: Number(document.getElementById('payAmount').value),
                odemeTipi: document.getElementById('payType').value,
                aciklama: document.getElementById('payNote').value
            });
            this.closeModal();
            this.toast('Ödeme kaydedildi ve trg_odeme_log IslemLog tablosuna yazdı.', 'success');
            this.loadReception();
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async openManualReservationModal() {
        const [rooms, guests] = await Promise.all([api.get('/odalar'), api.get('/misafirler')]);
        const today = this.isoDate(new Date());
        const t2 = new Date(); t2.setDate(t2.getDate() + 2);
        this.openModal('Manuel Rezervasyon (Çakışma Trigger Testi İçin İdeal)', `
            <div class="alert alert-warn">Aynı oda ve çakışan tarihler seçerseniz veritabanı seviyesinde <code>trg_rezervasyon_cakisma_kontrol</code> (HTTP 409) devreye girer.</div>
            <form onsubmit="app.submitManualReservation(event)">
                <label>Misafir
                    <select id="mrGuest">${guests.map(g => `<option value="${g.misafirId}">${this.esc(g.kullanici.ad)} ${this.esc(g.kullanici.soyad)} (${this.esc(g.kullanici.ePosta)})</option>`).join('')}</select>
                </label>
                <label>Oda
                    <select id="mrRoom">${rooms.map(o => `<option value="${o.odaId}">Oda ${this.esc(o.odaNumarasi)} — ${this.esc(o.odaTipi.tipAdi)} [${o.durum}]</option>`).join('')}</select>
                </label>
                <div class="form-row">
                    <label>Giriş Tarihi <input type="date" id="mrIn" value="${today}" required></label>
                    <label>Çıkış Tarihi <input type="date" id="mrOut" value="${this.isoDate(t2)}" required></label>
                </div>
                <label>Kişi Sayısı <input type="number" id="mrPax" min="1" value="1" required></label>
                <label>Not <input id="mrNote" placeholder="Telefonla rezervasyon / trigger testi"></label>
                <button type="submit" class="btn btn-gold btn-block">Rezervasyon Oluştur</button>
            </form>
        `);
    },

    async submitManualReservation(e) {
        e.preventDefault();
        try {
            const rez = await api.post('/rezervasyonlar', {
                misafirId: Number(document.getElementById('mrGuest').value),
                odaId: Number(document.getElementById('mrRoom').value),
                girisTarihi: document.getElementById('mrIn').value,
                cikisTarihi: document.getElementById('mrOut').value,
                kisiSayisi: Number(document.getElementById('mrPax').value),
                notlar: document.getElementById('mrNote').value
            });
            this.closeModal();
            this.toast(`Rezervasyon #${rez.rezervasyonId} oluşturuldu!`, 'success');
            this.loadReception();
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    // ================= YÖNETİCİ PANELİ =================
    async loadAdmin() {
        await Promise.all([
            this.loadMonthlyReport(),
            this.loadAdminCharts(),
            this.loadAdminTables(),
            this.loadAdminLogs()
        ]);
    },

    async loadMonthlyReport() {
        try {
            const yil = document.getElementById('reportYear').value;
            const ay = document.getElementById('reportMonth').value;
            const r = await api.get(`/raporlar/aylik?yil=${yil}&ay=${ay}`);
            document.getElementById('adminReportKpis').innerHTML = `
                <div class="kpi-card blue"><div class="kpi-label">Doluluk Oranı (SP3)</div><div class="kpi-value">%${Number(r.doluluk_orani_yuzde || 0).toFixed(2)}</div></div>
                <div class="kpi-card green"><div class="kpi-label">Aylık Tahsilat Geliri</div><div class="kpi-value">${this.fmtMoney(r.toplam_tahsilat_geliri)}</div></div>
                <div class="kpi-card"><div class="kpi-label">Dolu Oda Gecesi</div><div class="kpi-value">${r.toplam_dolu_oda_gecesi || 0} / ${r.toplam_kapasite_oda_gecesi || 0}</div></div>
                <div class="kpi-card amber"><div class="kpi-label">Rezervasyon / İptal</div><div class="kpi-value">${r.rezervasyon_sayisi || 0} / ${r.iptal_sayisi || 0}</div></div>
            `;
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async loadAdminCharts() {
        try {
            const [series, typeRev] = await Promise.all([
                api.get('/raporlar/son-12-ay'),
                api.get('/raporlar/oda-tipi-gelir')
            ]);
            this.lastChartData = series;
            this.lastRoomTypeRevenue = typeRev;
            setTimeout(() => {
                charts.drawLineChart('occupancyChart', series, 'doluluk_orani_yuzde', '#2563eb', '%');
                charts.drawBarChart('revenueChart', series, 'toplam_tahsilat_geliri', '#b8862d');
                charts.drawHorizontalBars('roomTypeChart', typeRev);
            }, 40);
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async loadAdminTables() {
        try {
            const [rooms, types, seasons, services, staff] = await Promise.all([
                api.get('/odalar'),
                api.get('/oda-tipleri'),
                api.get('/sezon-fiyatlari'),
                api.get('/ek-hizmetler'),
                api.get('/personel')
            ]);
            this.allRooms = rooms;
            this.roomTypes = types;
            this.services = services;
            this.staffList = staff;

            document.getElementById('adminRoomsBody').innerHTML = rooms.map(o => `
                <tr>
                    <td>${o.odaId}</td><td><strong>${this.esc(o.odaNumarasi)}</strong></td>
                    <td>${this.esc(o.odaTipi?.tipAdi)}</td><td>${o.kat}</td><td>${this.badge(o.durum)}</td>
                    <td><div class="btn-group">
                        <button class="btn btn-outline btn-sm" onclick='app.openRoomModal(${this.jsonArg(o)})'>Düzenle</button>
                        <button class="btn btn-danger btn-sm" onclick="app.deleteEntity('/odalar/${o.odaId}','Oda')">Sil</button>
                    </div></td>
                </tr>`).join('');

            document.getElementById('adminRoomTypesBody').innerHTML = types.map(t => `
                <tr>
                    <td>${t.odaTipiId}</td><td><strong>${this.esc(t.tipAdi)}</strong></td>
                    <td>${t.kapasite}</td><td>${this.esc(t.aciklama || '-')}</td>
                    <td><div class="btn-group">
                        <button class="btn btn-outline btn-sm" onclick='app.openRoomTypeModal(${this.jsonArg(t)})'>Düzenle</button>
                        <button class="btn btn-danger btn-sm" onclick="app.deleteEntity('/oda-tipleri/${t.odaTipiId}','Oda Tipi')">Sil</button>
                    </div></td>
                </tr>`).join('');

            document.getElementById('adminSeasonsBody').innerHTML = seasons.map(s => `
                <tr>
                    <td>${s.sezonFiyatiId}</td><td>${this.esc(s.odaTipi?.tipAdi)}</td><td>${this.esc(s.sezonAdi)}</td>
                    <td>${s.baslangicTarihi}</td><td>${s.bitisTarihi}</td><td><strong>${this.fmtMoney(s.fiyat)}</strong></td>
                    <td><div class="btn-group">
                        <button class="btn btn-outline btn-sm" onclick='app.openSeasonModal(${this.jsonArg(s)})'>Düzenle</button>
                        <button class="btn btn-danger btn-sm" onclick="app.deleteEntity('/sezon-fiyatlari/${s.sezonFiyatiId}','Sezon Fiyatı')">Sil</button>
                    </div></td>
                </tr>`).join('');

            document.getElementById('adminServicesBody').innerHTML = services.map(s => `
                <tr>
                    <td>${s.ekHizmetId}</td><td><strong>${this.esc(s.hizmetAdi)}</strong></td>
                    <td>${this.esc(s.aciklama || '-')}</td><td>${this.fmtMoney(s.birimFiyat)}</td>
                    <td>${s.aktif ? this.badge('AKTIF') : this.badge('IPTAL')}</td>
                    <td><div class="btn-group">
                        <button class="btn btn-outline btn-sm" onclick='app.openServiceModal(${this.jsonArg(s)})'>Düzenle</button>
                        <button class="btn btn-danger btn-sm" onclick="app.deleteEntity('/ek-hizmetler/${s.ekHizmetId}','Ek Hizmet')">Sil</button>
                    </div></td>
                </tr>`).join('');

            document.getElementById('adminStaffBody').innerHTML = staff.map(p => `
                <tr>
                    <td>${p.personelId}</td><td><strong>${this.esc(p.kullanici?.ad)} ${this.esc(p.kullanici?.soyad)}</strong></td>
                    <td>${this.esc(p.kullanici?.ePosta)}</td><td>${this.badge(p.kullanici?.rol)}</td>
                    <td>${this.esc(p.unvan)}</td><td>${this.esc(p.departman)}</td><td>${this.fmtMoney(p.maas)}</td>
                    <td><div class="btn-group">
                        <button class="btn btn-outline btn-sm" onclick='app.openStaffModal(${this.jsonArg(p)})'>Düzenle</button>
                        <button class="btn btn-danger btn-sm" onclick="app.deleteEntity('/personel/${p.personelId}','Personel')">Sil</button>
                    </div></td>
                </tr>`).join('');
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async loadAdminLogs() {
        try {
            const logs = await api.get('/loglar');
            document.getElementById('adminLogsBody').innerHTML = logs.length
                ? logs.map(l => `
                    <tr>
                        <td>#${l.logId}</td>
                        <td>${this.fmtDateTime(l.tarih)}</td>
                        <td><code>${this.esc(l.tabloAdi)}</code></td>
                        <td>${this.badge(l.islemTipi)}</td>
                        <td>${l.kayitId ?? '-'}</td>
                        <td>${this.esc(l.aciklama)}</td>
                    </tr>`).join('')
                : `<tr><td colspan="6" class="empty-state">Henüz log kaydı yok.</td></tr>`;
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    async deleteEntity(path, label) {
        if (!confirm(`Bu ${label} kaydı silinsin mi?`)) return;
        try {
            await api.del(path);
            this.toast(`${label} silindi.`, 'success');
            this.loadAdminTables();
        } catch (err) {
            this.toast(err.message, 'error');
        }
    },

    // --- CRUD Modalları ---
    openRoomModal(o = null) {
        this.openModal(o ? `Oda Düzenle (#${o.odaId})` : 'Yeni Oda Ekle', `
            <form onsubmit="app.saveEntity(event, '/odalar', ${o ? o.odaId : 'null'}, () => ({
                odaNumarasi: document.getElementById('fOdaNo').value,
                odaTipiId: Number(document.getElementById('fOdaTip').value),
                kat: Number(document.getElementById('fOdaKat').value),
                durum: document.getElementById('fOdaDurum').value
            }))">
                <div class="form-row">
                    <label>Oda Numarası <input id="fOdaNo" value="${this.esc(o?.odaNumarasi || '')}" required></label>
                    <label>Kat <input type="number" min="0" id="fOdaKat" value="${o?.kat ?? 1}" required></label>
                </div>
                <label>Oda Tipi <select id="fOdaTip">${this.roomTypes.map(t => `<option value="${t.odaTipiId}" ${o?.odaTipi?.odaTipiId === t.odaTipiId ? 'selected' : ''}>${this.esc(t.tipAdi)}</option>`).join('')}</select></label>
                <label>Durum <select id="fOdaDurum">${['BOS','DOLU','TEMIZLIKTE','BAKIMDA'].map(d => `<option ${o?.durum === d ? 'selected' : ''}>${d}</option>`).join('')}</select></label>
                <button type="submit" class="btn btn-gold btn-block">Kaydet</button>
            </form>
        `);
    },

    openRoomTypeModal(t = null) {
        this.openModal(t ? `Oda Tipi Düzenle (#${t.odaTipiId})` : 'Yeni Oda Tipi', `
            <form onsubmit="app.saveEntity(event, '/oda-tipleri', ${t ? t.odaTipiId : 'null'}, () => ({
                tipAdi: document.getElementById('fTipAd').value,
                kapasite: Number(document.getElementById('fTipKap').value),
                aciklama: document.getElementById('fTipAcik').value
            }))">
                <div class="form-row">
                    <label>Tip Adı <input id="fTipAd" value="${this.esc(t?.tipAdi || '')}" required></label>
                    <label>Kapasite <input type="number" min="1" max="10" id="fTipKap" value="${t?.kapasite ?? 2}" required></label>
                </div>
                <label>Açıklama <textarea id="fTipAcik" rows="2">${this.esc(t?.aciklama || '')}</textarea></label>
                <button type="submit" class="btn btn-gold btn-block">Kaydet</button>
            </form>
        `);
    },

    openSeasonModal(s = null) {
        this.openModal(s ? `Sezon Fiyatı Düzenle (#${s.sezonFiyatiId})` : 'Yeni Sezon Fiyatı', `
            <form onsubmit="app.saveEntity(event, '/sezon-fiyatlari', ${s ? s.sezonFiyatiId : 'null'}, () => ({
                odaTipiId: Number(document.getElementById('fSfTip').value),
                sezonAdi: document.getElementById('fSfAd').value,
                baslangicTarihi: document.getElementById('fSfBas').value,
                bitisTarihi: document.getElementById('fSfBit').value,
                fiyat: Number(document.getElementById('fSfFiyat').value)
            }))">
                <label>Oda Tipi <select id="fSfTip">${this.roomTypes.map(t => `<option value="${t.odaTipiId}" ${s?.odaTipi?.odaTipiId === t.odaTipiId ? 'selected' : ''}>${this.esc(t.tipAdi)}</option>`).join('')}</select></label>
                <div class="form-row">
                    <label>Sezon Adı <input id="fSfAd" value="${this.esc(s?.sezonAdi || 'Özel Sezon')}" required></label>
                    <label>Gecelik Fiyat (TL) <input type="number" step="0.01" min="0.01" id="fSfFiyat" value="${s?.fiyat ?? ''}" required></label>
                </div>
                <div class="form-row">
                    <label>Başlangıç <input type="date" id="fSfBas" value="${s?.baslangicTarihi || ''}" required></label>
                    <label>Bitiş (hariç) <input type="date" id="fSfBit" value="${s?.bitisTarihi || ''}" required></label>
                </div>
                <p class="small muted">Çakışan sezon tarihleri <code>trg_sezon_cakisma_kontrol</code> trigger'ı ile engellenir.</p>
                <button type="submit" class="btn btn-gold btn-block">Kaydet</button>
            </form>
        `);
    },

    openServiceModal(s = null) {
        this.openModal(s ? `Ek Hizmet Düzenle (#${s.ekHizmetId})` : 'Yeni Ek Hizmet', `
            <form onsubmit="app.saveEntity(event, '/ek-hizmetler', ${s ? s.ekHizmetId : 'null'}, () => ({
                hizmetAdi: document.getElementById('fEhAd').value,
                birimFiyat: Number(document.getElementById('fEhFiyat').value),
                aciklama: document.getElementById('fEhAcik').value,
                aktif: document.getElementById('fEhAktif').value === 'true'
            }))">
                <div class="form-row">
                    <label>Hizmet Adı <input id="fEhAd" value="${this.esc(s?.hizmetAdi || '')}" required></label>
                    <label>Birim Fiyat (TL) <input type="number" step="0.01" min="0" id="fEhFiyat" value="${s?.birimFiyat ?? ''}" required></label>
                </div>
                <label>Açıklama <textarea id="fEhAcik" rows="2">${this.esc(s?.aciklama || '')}</textarea></label>
                <label>Durum <select id="fEhAktif"><option value="true" ${s?.aktif !== false ? 'selected' : ''}>Aktif</option><option value="false" ${s?.aktif === false ? 'selected' : ''}>Pasif</option></select></label>
                <button type="submit" class="btn btn-gold btn-block">Kaydet</button>
            </form>
        `);
    },

    openStaffModal(p = null) {
        this.openModal(p ? `Personel Düzenle (#${p.personelId})` : 'Yeni Personel', `
            <form onsubmit="app.saveEntity(event, '/personel', ${p ? p.personelId : 'null'}, () => ({
                ad: document.getElementById('fPAd').value,
                soyad: document.getElementById('fPSoyad').value,
                ePosta: document.getElementById('fPEmail').value,
                sifre: document.getElementById('fPSifre').value || null,
                rol: document.getElementById('fPRol').value,
                unvan: document.getElementById('fPUnvan').value,
                departman: document.getElementById('fPDep').value,
                maas: Number(document.getElementById('fPMaas').value || 0),
                iseBaslamaTarihi: document.getElementById('fPTarih').value || null
            }))">
                <div class="form-row">
                    <label>Ad <input id="fPAd" value="${this.esc(p?.kullanici?.ad || '')}" required></label>
                    <label>Soyad <input id="fPSoyad" value="${this.esc(p?.kullanici?.soyad || '')}" required></label>
                </div>
                <div class="form-row">
                    <label>E-posta <input type="email" id="fPEmail" value="${this.esc(p?.kullanici?.ePosta || '')}" required></label>
                    <label>Şifre ${p ? '(boş bırakılırsa değişmez)' : '(zorunlu)'} <input type="password" id="fPSifre" ${p ? '' : 'required minlength="6"'}></label>
                </div>
                <div class="form-row">
                    <label>Rol <select id="fPRol">${['RESEPSIYON','YONETICI'].map(r => `<option ${p?.kullanici?.rol === r ? 'selected' : ''}>${r}</option>`).join('')}</select></label>
                    <label>Ünvan <input id="fPUnvan" value="${this.esc(p?.unvan || '')}" required></label>
                </div>
                <div class="form-row">
                    <label>Departman <input id="fPDep" value="${this.esc(p?.departman || 'On Buro')}" required></label>
                    <label>Maaş (TL) <input type="number" step="0.01" id="fPMaas" value="${p?.maas ?? 32000}"></label>
                </div>
                <label>İşe Başlama Tarihi <input type="date" id="fPTarih" value="${p?.iseBaslamaTarihi || this.isoDate(new Date())}"></label>
                <button type="submit" class="btn btn-gold btn-block">Kaydet</button>
            </form>
        `);
    },

    async saveEntity(e, basePath, id, payloadFn) {
        e.preventDefault();
        try {
            const payload = payloadFn();
            if (id) await api.put(`${basePath}/${id}`, payload);
            else await api.post(basePath, payload);
            this.closeModal();
            this.toast('Kayıt başarıyla kaydedildi.', 'success');
            this.loadAdminTables();
        } catch (err) {
            this.toast(err.message, 'error');
        }
    }
};

document.addEventListener('DOMContentLoaded', () => app.init());
