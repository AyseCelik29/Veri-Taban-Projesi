// YALNIZCA Spring Boot backend / PostgreSQL calismiyorken arayuzu onizlemek icin kullanilan
// acikca etiketlenmis demo katmani. Gercek backend calisirken ASLA devreye girmez.
const previewMock = {
    active: false,
    nextRezId: 240,
    nextStayId: 110,
    nextPayId: 310,
    nextLogId: 40,

    roomTypes: [
        { odaTipiId: 1, tipAdi: 'Standart Tek Kişilik', kapasite: 1, aciklama: 'Şehir manzaralı, konforlu tek kişilik yatak, çalışma masası, ücretsiz Wi-Fi.' },
        { odaTipiId: 2, tipAdi: 'Standart Çift Kişilik', kapasite: 2, aciklama: 'Geniş çift kişilik yatak, balkon, klima, minibar ve akıllı TV.' },
        { odaTipiId: 3, tipAdi: 'Deluxe', kapasite: 2, aciklama: 'Deniz manzaralı üst kat odası, jakuzili banyo, oturma alanı ve espresso makinesi.' },
        { odaTipiId: 4, tipAdi: 'Aile Odası', kapasite: 4, aciklama: 'Bir çift kişilik ve iki tek kişilik yatak, geniş banyo ve çocuk dostu donanım.' },
        { odaTipiId: 5, tipAdi: 'Kral Dairesi', kapasite: 4, aciklama: 'Panoramik teraslı lüks süit, özel salon, yemek alanı ve VIP oda servisi.' }
    ],

    services: [
        { ekHizmetId: 1, hizmetAdi: 'Açık Büfe Kahvaltı', aciklama: 'Zengin yerel ve uluslararası açık büfe kahvaltı.', birimFiyat: 350, aktif: true },
        { ekHizmetId: 2, hizmetAdi: 'Havaalanı Transferi', aciklama: 'Özel araç ile tek yön transfer.', birimFiyat: 1200, aktif: true },
        { ekHizmetId: 3, hizmetAdi: 'Spa & Masaj Paketi', aciklama: '60 dk klasik masaj, sauna ve hamam.', birimFiyat: 1500, aktif: true },
        { ekHizmetId: 4, hizmetAdi: 'Minibar Paketi', aciklama: 'Alkolsüz içecekler ve atıştırmalıklar.', birimFiyat: 450, aktif: true },
        { ekHizmetId: 5, hizmetAdi: 'Oda Servisi Menü', aciklama: '24 saat sıcak yemek paketi.', birimFiyat: 650, aktif: true },
        { ekHizmetId: 6, hizmetAdi: 'Geç Check-out', aciklama: 'Saat 16:00\'ya kadar kullanım.', birimFiyat: 900, aktif: true }
    ],

    initData() {
        if (this._ready) return;
        this._ready = true;
        const today = new Date().toISOString().slice(0, 10);
        const addDays = (n) => { const d = new Date(); d.setDate(d.getDate() + n); return d.toISOString().slice(0, 10); };
        const basePrice = { 1: 1750, 2: 2750, 3: 4500, 4: 6000, 5: 11875 };

        this.rooms = [
            { odaId: 1, odaNumarasi: '101', kat: 1, durum: 'BOS', odaTipi: this.roomTypes[0] },
            { odaId: 2, odaNumarasi: '102', kat: 1, durum: 'BOS', odaTipi: this.roomTypes[0] },
            { odaId: 3, odaNumarasi: '104', kat: 1, durum: 'DOLU', odaTipi: this.roomTypes[1] },
            { odaId: 4, odaNumarasi: '105', kat: 1, durum: 'DOLU', odaTipi: this.roomTypes[1] },
            { odaId: 5, odaNumarasi: '201', kat: 2, durum: 'BOS', odaTipi: this.roomTypes[1] },
            { odaId: 6, odaNumarasi: '202', kat: 2, durum: 'TEMIZLIKTE', odaTipi: this.roomTypes[1] },
            { odaId: 7, odaNumarasi: '204', kat: 2, durum: 'DOLU', odaTipi: this.roomTypes[2] },
            { odaId: 8, odaNumarasi: '205', kat: 2, durum: 'BOS', odaTipi: this.roomTypes[2] },
            { odaId: 9, odaNumarasi: '301', kat: 3, durum: 'TEMIZLIKTE', odaTipi: this.roomTypes[2] },
            { odaId: 10, odaNumarasi: '303', kat: 3, durum: 'BOS', odaTipi: this.roomTypes[3] },
            { odaId: 11, odaNumarasi: '306', kat: 3, durum: 'BAKIMDA', odaTipi: this.roomTypes[3] },
            { odaId: 12, odaNumarasi: '403', kat: 4, durum: 'BOS', odaTipi: this.roomTypes[4] }
        ];

        this.seasons = this.roomTypes.map((t, i) => ({
            sezonFiyatiId: i + 1, odaTipi: t, sezonAdi: 'Aralık / Yılbaşı Sezonu',
            baslangicTarihi: '2026-12-01', bitisTarihi: '2027-01-01', fiyat: basePrice[t.odaTipiId]
        }));

        this.staff = [
            { personelId: 1, unvan: 'Genel Müdür', departman: 'Yönetim', maas: 65000, iseBaslamaTarihi: '2022-03-01', kullanici: { ad: 'Ayşe', soyad: 'Çelik', ePosta: 'yonetici@otel.com', rol: 'YONETICI' } },
            { personelId: 2, unvan: 'Kıdemli Resepsiyonist', departman: 'Ön Büro', maas: 38000, iseBaslamaTarihi: '2023-06-15', kullanici: { ad: 'Elif Sudem', soyad: 'Kurt', ePosta: 'resepsiyon@otel.com', rol: 'RESEPSIYON' } },
            { personelId: 3, unvan: 'Kat Görevlisi', departman: 'Temizlik', maas: 29000, iseBaslamaTarihi: '2024-02-01', kullanici: { ad: 'Hasan', soyad: 'Kaya', ePosta: 'hasan.kaya@otel.com', rol: 'RESEPSIYON' } }
        ];

        this.guests = [
            { misafirId: 1, telefon: '0532 100 00 01', kullanici: { kullaniciId: 10, ad: 'Deniz', soyad: 'Arslan', ePosta: 'misafir@otel.com', rol: 'MISAFIR' } },
            { misafirId: 2, telefon: '0533 214 55 90', kullanici: { kullaniciId: 11, ad: 'Kerem', soyad: 'Yıldız', ePosta: 'kerem.yildiz@ornekmail.com', rol: 'MISAFIR' } },
            { misafirId: 3, telefon: '0535 442 18 77', kullanici: { kullaniciId: 12, ad: 'Selin', soyad: 'Özkan', ePosta: 'selin.ozkan@ornekmail.com', rol: 'MISAFIR' } }
        ];

        this.reservations = [
            { rezervasyonId: 231, misafir: this.guests[0], oda: this.rooms[0], girisTarihi: today, cikisTarihi: addDays(2), kisiSayisi: 1, toplamTutar: 3500, durum: 'ONAYLANDI', notlar: 'Bugün giriş yapacak' },
            { rezervasyonId: 232, misafir: this.guests[1], oda: this.rooms[2], girisTarihi: addDays(-3), cikisTarihi: today, kisiSayisi: 2, toplamTutar: 8250, durum: 'GIRIS_YAPILDI', notlar: 'Bugün çıkış yapacak' },
            { rezervasyonId: 233, misafir: this.guests[2], oda: this.rooms[6], girisTarihi: addDays(-1), cikisTarihi: addDays(3), kisiSayisi: 2, toplamTutar: 18000, durum: 'GIRIS_YAPILDI', notlar: 'Aktif konaklama' },
            { rezervasyonId: 234, misafir: this.guests[0], oda: this.rooms[7], girisTarihi: addDays(15), cikisTarihi: addDays(18), kisiSayisi: 2, toplamTutar: 13500, durum: 'ONAYLANDI', notlar: 'İleri tarihli' }
        ];

        this.stays = [
            { konaklamaId: 101, rezervasyon: this.reservations[1], gercekGirisTarihi: addDays(-3) + 'T14:00:00', gercekCikisTarihi: null, toplamTutar: 8950, durum: 'AKTIF', hizmetler: [{ ekHizmet: this.services[0], adet: 2, birimFiyat: 350 }] },
            { konaklamaId: 102, rezervasyon: this.reservations[2], gercekGirisTarihi: addDays(-1) + 'T15:00:00', gercekCikisTarihi: null, toplamTutar: 19500, durum: 'AKTIF', hizmetler: [{ ekHizmet: this.services[2], adet: 1, birimFiyat: 1500 }] }
        ];

        this.payments = [
            { odemeId: 301, konaklama: this.stays[0], tutar: 2000, odemeTipi: 'KREDI_KARTI', odemeTarihi: addDays(-2) + 'T11:20:00', aciklama: 'Ön ödeme / depozito' },
            { odemeId: 302, konaklama: { konaklamaId: 98, rezervasyon: { oda: this.rooms[11] } }, tutar: 35625, odemeTipi: 'HAVALE', odemeTarihi: addDays(-8) + 'T10:45:00', aciklama: 'Check-out kapanış tahsilatı' }
        ];

        this.logs = [
            { logId: 39, tarih: new Date().toISOString(), tabloAdi: 'REZERVASYON', islemTipi: 'INSERT', kayitId: 234, aciklama: 'Yeni rezervasyon oluşturuldu. Oda ID: 8, Tutar: 13500.00 TL' },
            { logId: 38, tarih: new Date().toISOString(), tabloAdi: 'ODEME', islemTipi: 'INSERT', kayitId: 301, aciklama: 'Yeni ödeme alındı. Konaklama ID: 101, Tutar: 2000.00 TL, Tip: KREDI_KARTI' },
            { logId: 37, tarih: new Date().toISOString(), tabloAdi: 'REZERVASYON', islemTipi: 'UPDATE', kayitId: 232, aciklama: 'Rezervasyon güncellendi. Durum: ONAYLANDI -> GIRIS_YAPILDI' }
        ];

        this.notifications = [
            { gonderimTarihi: new Date().toISOString(), aliciEposta: 'misafir@otel.com', konu: 'Rezervasyon Onayı #231', icerik: 'Sayın Deniz Arslan, Oda 101 rezervasyonunuz onaylanmıştır.', durum: 'GONDERILDI' }
        ];
    },

    enableBanner() {
        if (this.active) return;
        this.active = true;
        this.initData();
        const banner = document.createElement('div');
        banner.style.cssText = 'background:#fef3c7;color:#92400e;border-bottom:1px solid #f59e0b;padding:9px 16px;text-align:center;font-size:0.86rem;font-weight:600;position:sticky;top:70px;z-index:35;';
        banner.innerHTML = '⚠️ Önizleme Modu: Spring Boot / PostgreSQL henüz çalışmadığı için arayüz örnek verilerle çalışıyor. Gerçek DB bağlandığında otomatik devre dışı kalır.';
        document.body.insertBefore(banner, document.getElementById('mainContent'));
    },

    nightCount(a, b) {
        return Math.max(1, Math.round((new Date(b) - new Date(a)) / 86400000));
    },

    async handle(method, path, body) {
        this.initData();
        const [route, qs] = path.split('?');
        const params = new URLSearchParams(qs || '');

        if (route === '/auth/login' && method === 'POST') {
            const email = (body.ePosta || '').toLowerCase();
            if (email === 'yonetici@otel.com') return { token: 'demo-jwt', kullaniciId: 1, personelId: 1, adSoyad: 'Ayşe Çelik', ePosta: email, rol: 'YONETICI' };
            if (email === 'resepsiyon@otel.com') return { token: 'demo-jwt', kullaniciId: 2, personelId: 2, adSoyad: 'Elif Sudem Kurt', ePosta: email, rol: 'RESEPSIYON' };
            return { token: 'demo-jwt', kullaniciId: 10, misafirId: 1, adSoyad: 'Deniz Arslan', ePosta: email || 'misafir@otel.com', rol: 'MISAFIR' };
        }
        if (route === '/auth/register' && method === 'POST') {
            return { token: 'demo-jwt', kullaniciId: 99, misafirId: 1, adSoyad: `${body.ad} ${body.soyad}`, ePosta: body.ePosta, rol: 'MISAFIR' };
        }

        if (route === '/oda-tipleri' && method === 'GET') return this.roomTypes;
        if (route === '/odalar' && method === 'GET') return this.rooms;
        if (route === '/sezon-fiyatlari' && method === 'GET') return this.seasons;
        if (route === '/ek-hizmetler' && method === 'GET') return this.services;
        if (route === '/personel' && method === 'GET') return this.staff;
        if (route === '/misafirler' && method === 'GET') return this.guests;
        if (route === '/loglar' && method === 'GET') return this.logs;
        if (route === '/bildirimler/benim' && method === 'GET') return this.notifications;
        if (route === '/odemeler' && method === 'GET') return this.payments;

        if (route === '/odalar/musait' && method === 'GET') {
            const g = params.get('girisTarihi'), c = params.get('cikisTarihi'), t = params.get('odaTipiId');
            const nights = this.nightCount(g, c);
            return this.rooms
                .filter(o => o.durum !== 'BAKIMDA' && (!t || o.odaTipi.odaTipiId === Number(t)))
                .filter(o => !this.reservations.some(r => r.oda.odaId === o.odaId && ['BEKLEMEDE','ONAYLANDI','GIRIS_YAPILDI'].includes(r.durum) && g < r.cikisTarihi && c > r.girisTarihi))
                .map(o => {
                    const sf = this.seasons.find(s => s.odaTipi.odaTipiId === o.odaTipi.odaTipiId);
                    return {
                        oda_id: o.odaId, oda_numarasi: o.odaNumarasi, kat: o.kat,
                        oda_tipi_id: o.odaTipi.odaTipiId, tip_adi: o.odaTipi.tipAdi, kapasite: o.odaTipi.kapasite,
                        aciklama: o.odaTipi.aciklama, guncel_oda_durumu: o.durum,
                        gece_sayisi: nights, donem_toplam_oda_tutari: (sf ? sf.fiyat : 2000) * nights
                    };
                });
        }

        if (route === '/rezervasyonlar/benim' && method === 'GET') return this.reservations.filter(r => r.misafir.misafirId === 1);
        if (route === '/konaklamalar/benim' && method === 'GET') return this.stays;
        if (route === '/konaklamalar' && method === 'GET') {
            const d = params.get('durum');
            return d ? this.stays.filter(s => s.durum === d) : this.stays;
        }

        if (route === '/rezervasyonlar' && method === 'POST') {
            const overlap = this.reservations.some(r =>
                r.oda.odaId === Number(body.odaId) &&
                ['BEKLEMEDE', 'ONAYLANDI', 'GIRIS_YAPILDI'].includes(r.durum) &&
                body.girisTarihi < r.cikisTarihi && body.cikisTarihi > r.girisTarihi
            );
            if (overlap) {
                const err = new Error(`Seçilen oda (${body.odaId}) için ${body.girisTarihi} - ${body.cikisTarihi} tarihleri arasında çakışan aktif rezervasyon bulunmaktadır. (TRIGGER 23505 Önizleme)`);
                err.status = 409;
                throw err;
            }
            const oda = this.rooms.find(o => o.odaId === Number(body.odaId)) || this.rooms[0];
            const sf = this.seasons.find(s => s.odaTipi.odaTipiId === oda.odaTipi.odaTipiId);
            const misafir = this.guests.find(g => g.misafirId === Number(body.misafirId)) || this.guests[0];
            const rez = {
                rezervasyonId: this.nextRezId++, misafir, oda,
                girisTarihi: body.girisTarihi, cikisTarihi: body.cikisTarihi,
                kisiSayisi: body.kisiSayisi || 1,
                toplamTutar: (sf ? sf.fiyat : 2000) * this.nightCount(body.girisTarihi, body.cikisTarihi),
                durum: 'ONAYLANDI', notlar: body.notlar
            };
            this.reservations.unshift(rez);
            this.logs.unshift({ logId: this.nextLogId++, tarih: new Date().toISOString(), tabloAdi: 'REZERVASYON', islemTipi: 'INSERT', kayitId: rez.rezervasyonId, aciklama: `Yeni rezervasyon. Oda ${oda.odaNumarasi}, Tutar: ${rez.toplamTutar} TL` });
            return rez;
        }

        const cancelMatch = route.match(/^\/rezervasyonlar\/(\d+)\/iptal$/);
        if (cancelMatch && method === 'PUT') {
            const r = this.reservations.find(x => x.rezervasyonId === Number(cancelMatch[1]));
            if (r) { r.durum = 'IPTAL'; this.logs.unshift({ logId: this.nextLogId++, tarih: new Date().toISOString(), tabloAdi: 'REZERVASYON', islemTipi: 'UPDATE', kayitId: r.rezervasyonId, aciklama: 'ONAYLANDI -> IPTAL' }); }
            return r;
        }

        if (route === '/resepsiyon/bugun-giris-cikis') {
            const today = new Date().toISOString().slice(0, 10);
            return this.reservations
                .filter(r => r.durum !== 'IPTAL' && (r.girisTarihi === today || r.cikisTarihi === today || r.durum === 'GIRIS_YAPILDI'))
                .map(r => {
                    const st = this.stays.find(s => s.rezervasyon.rezervasyonId === r.rezervasyonId);
                    return {
                        rezervasyon_id: r.rezervasyonId, konaklama_id: st ? st.konaklamaId : null,
                        oda_numarasi: r.oda.odaNumarasi, oda_tipi: r.oda.odaTipi.tipAdi,
                        misafir_ad_soyad: `${r.misafir.kullanici.ad} ${r.misafir.kullanici.soyad}`,
                        misafir_eposta: r.misafir.kullanici.ePosta, misafir_telefon: r.misafir.telefon,
                        giris_tarihi: r.girisTarihi, cikis_tarihi: r.cikisTarihi,
                        rezervasyon_durumu: r.durum, konaklama_durumu: st ? st.durum : null,
                        guncel_tutar: st ? st.toplamTutar : r.toplamTutar,
                        hareket_tipi: r.girisTarihi === today && r.durum === 'ONAYLANDI' ? 'BUGUN_GIRIS' : (r.cikisTarihi === today && r.durum === 'GIRIS_YAPILDI' ? 'BUGUN_CIKIS' : 'KONAKLIYOR')
                    };
                });
        }

        if (route === '/resepsiyon/oda-durumlari') {
            return this.rooms.map(o => ({
                oda_id: o.odaId, oda_numarasi: o.odaNumarasi, kat: o.kat, guncel_durum: o.durum,
                oda_tipi: o.odaTipi.tipAdi, son_temizlik_tarihi: new Date(Date.now() - 86400000).toISOString(),
                son_temizleyen_personel: 'Hasan Kaya',
                aktif_misafir_ad_soyad: o.durum === 'DOLU' ? 'Aktif Misafir' : null
            }));
        }

        if (route === '/konaklamalar/checkin' && method === 'POST') {
            const r = this.reservations.find(x => x.rezervasyonId === Number(body.rezervasyonId));
            r.durum = 'GIRIS_YAPILDI';
            r.oda.durum = 'DOLU';
            const k = { konaklamaId: this.nextStayId++, rezervasyon: r, gercekGirisTarihi: new Date().toISOString(), gercekCikisTarihi: null, toplamTutar: r.toplamTutar, durum: 'AKTIF', hizmetler: [] };
            this.stays.unshift(k);
            return k;
        }

        const detailMatch = route.match(/^\/konaklamalar\/(\d+)$/);
        if (detailMatch && method === 'GET') {
            const k = this.stays.find(x => x.konaklamaId === Number(detailMatch[1]));
            const odenen = this.payments.filter(p => p.konaklama.konaklamaId === k.konaklamaId).reduce((a, b) => a + b.tutar, 0);
            return { konaklama: k, hesaplananToplam: k.toplamTutar, odenenToplam: odenen, kalanTutar: Math.max(0, k.toplamTutar - odenen), hizmetler: k.hizmetler || [], odemeler: [] };
        }

        const svcMatch = route.match(/^\/konaklamalar\/(\d+)\/hizmetler$/);
        if (svcMatch && method === 'POST') {
            const k = this.stays.find(x => x.konaklamaId === Number(svcMatch[1]));
            const h = this.services.find(x => x.ekHizmetId === Number(body.ekHizmetId));
            k.hizmetler.push({ ekHizmet: h, adet: body.adet, birimFiyat: h.birimFiyat });
            k.toplamTutar += h.birimFiyat * body.adet;
            return { yeniToplamTutar: k.toplamTutar };
        }

        const coMatch = route.match(/^\/konaklamalar\/(\d+)\/checkout$/);
        if (coMatch && method === 'POST') {
            if (body.simulateError) {
                throw new Error('ROLLBACK TESTİ BAŞARILI (Önizleme): Hata simüle edildi; konaklama AKTIF, oda DOLU kaldı ve ödeme kaydedilmedi!');
            }
            const k = this.stays.find(x => x.konaklamaId === Number(coMatch[1]));
            const odenen = this.payments.filter(p => p.konaklama.konaklamaId === k.konaklamaId).reduce((a, b) => a + b.tutar, 0);
            const kalan = Math.max(0, k.toplamTutar - odenen);
            k.durum = 'TAMAMLANDI';
            k.gercekCikisTarihi = new Date().toISOString();
            k.rezervasyon.durum = 'TAMAMLANDI';
            k.rezervasyon.oda.durum = 'TEMIZLIKTE';
            if (kalan > 0) this.payments.unshift({ odemeId: this.nextPayId++, konaklama: k, tutar: kalan, odemeTipi: body.odemeTipi, odemeTarihi: new Date().toISOString(), aciklama: body.aciklama });
            this.logs.unshift({ logId: this.nextLogId++, tarih: new Date().toISOString(), tabloAdi: 'ODEME', islemTipi: 'INSERT', kayitId: this.nextPayId - 1, aciklama: `Check-out ödemesi: ${kalan} TL (${body.odemeTipi})` });
            return { tahsilEdilenKalan: kalan, odaDurumu: 'TEMIZLIKTE' };
        }

        if (route === '/temizlik' && method === 'POST') {
            const oda = this.rooms.find(o => o.odaId === Number(body.odaId));
            if (oda && body.durum === 'TAMAMLANDI') oda.durum = 'BOS';
            return { ok: true };
        }

        if (route === '/odemeler' && method === 'POST') {
            const k = this.stays.find(x => x.konaklamaId === Number(body.konaklamaId));
            const p = { odemeId: this.nextPayId++, konaklama: k, tutar: body.tutar, odemeTipi: body.odemeTipi, odemeTarihi: new Date().toISOString(), aciklama: body.aciklama };
            this.payments.unshift(p);
            this.logs.unshift({ logId: this.nextLogId++, tarih: new Date().toISOString(), tabloAdi: 'ODEME', islemTipi: 'INSERT', kayitId: p.odemeId, aciklama: `Ara ödeme: ${p.tutar} TL` });
            return p;
        }

        if (route === '/raporlar/aylik') {
            return { yil: Number(params.get('yil') || 2026), ay: Number(params.get('ay') || 12), toplam_oda_sayisi: 24, aydaki_gun_sayisi: 31, toplam_dolu_oda_gecesi: 486, toplam_kapasite_oda_gecesi: 744, doluluk_orani_yuzde: 65.32, toplam_tahsilat_geliri: 642500, rezervasyon_sayisi: 29, iptal_sayisi: 3 };
        }

        if (route === '/raporlar/son-12-ay') {
            const occ = [42, 46, 51, 58, 66, 79, 91, 94, 78, 62, 54, 65.3];
            const rev = [285000, 310000, 360000, 445000, 520000, 740000, 920000, 965000, 710000, 495000, 420000, 642500];
            const now = new Date();
            return occ.map((v, idx) => {
                const d = new Date(now.getFullYear(), now.getMonth() - (11 - idx), 1);
                return { yil: d.getFullYear(), ay: d.getMonth() + 1, doluluk_orani_yuzde: v, toplam_tahsilat_geliri: rev[idx] };
            });
        }

        if (route === '/raporlar/oda-tipi-gelir') {
            return [
                { tip_adi: 'Kral Dairesi', toplam_gelir: 1980000 },
                { tip_adi: 'Aile Odası', toplam_gelir: 1520000 },
                { tip_adi: 'Deluxe', toplam_gelir: 1410000 },
                { tip_adi: 'Standart Çift Kişilik', toplam_gelir: 980000 },
                { tip_adi: 'Standart Tek Kişilik', toplam_gelir: 420000 }
            ];
        }

        return { ok: true };
    }
};
