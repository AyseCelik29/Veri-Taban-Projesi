// Bagimsiz (CDN gerektirmeyen) HTML5 Canvas grafik cizim yardimcisi
const charts = {
    ayKisa: ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'],

    prepCanvas(id, height) {
        const canvas = document.getElementById(id);
        if (!canvas) return null;
        const dpr = window.devicePixelRatio || 1;
        const width = canvas.parentElement.clientWidth - 4;
        const h = height || 250;
        canvas.width = Math.max(width, 300) * dpr;
        canvas.height = h * dpr;
        canvas.style.width = Math.max(width, 300) + 'px';
        canvas.style.height = h + 'px';
        const ctx = canvas.getContext('2d');
        ctx.scale(dpr, dpr);
        ctx.clearRect(0, 0, Math.max(width, 300), h);
        return { ctx, w: Math.max(width, 300), h };
    },

    drawLineChart(id, rows, valueKey, color, suffix) {
        const c = this.prepCanvas(id, 250);
        if (!c || !rows || !rows.length) return;
        const { ctx, w, h } = c;
        const pad = { top: 26, right: 20, bottom: 38, left: 48 };
        const plotW = w - pad.left - pad.right;
        const plotH = h - pad.top - pad.bottom;

        const values = rows.map(r => Number(r[valueKey] || 0));
        const maxVal = Math.max(10, Math.ceil(Math.max(...values) * 1.2 / 10) * 10);

        // Grid cizgileri
        ctx.strokeStyle = '#e2e8f0';
        ctx.lineWidth = 1;
        ctx.font = '11px Segoe UI, sans-serif';
        ctx.fillStyle = '#64748b';
        for (let i = 0; i <= 4; i++) {
            const y = pad.top + (plotH * i) / 4;
            const val = Math.round(maxVal * (1 - i / 4));
            ctx.beginPath();
            ctx.moveTo(pad.left, y);
            ctx.lineTo(w - pad.right, y);
            ctx.stroke();
            ctx.textAlign = 'right';
            ctx.fillText(val + (suffix || ''), pad.left - 8, y + 4);
        }

        const step = rows.length > 1 ? plotW / (rows.length - 1) : plotW;
        const points = rows.map((r, i) => ({
            x: pad.left + i * step,
            y: pad.top + plotH - (values[i] / maxVal) * plotH,
            label: `${this.ayKisa[(r.ay || 1) - 1]} ${String(r.yil || '').slice(-2)}`,
            val: values[i]
        }));

        // Dolgu alani
        ctx.beginPath();
        ctx.moveTo(points[0].x, pad.top + plotH);
        points.forEach(p => ctx.lineTo(p.x, p.y));
        ctx.lineTo(points[points.length - 1].x, pad.top + plotH);
        ctx.closePath();
        const grad = ctx.createLinearGradient(0, pad.top, 0, pad.top + plotH);
        grad.addColorStop(0, 'rgba(37, 99, 235, 0.22)');
        grad.addColorStop(1, 'rgba(37, 99, 235, 0.01)');
        ctx.fillStyle = grad;
        ctx.fill();

        // Cizgi
        ctx.beginPath();
        ctx.strokeStyle = color || '#2563eb';
        ctx.lineWidth = 2.5;
        points.forEach((p, i) => i === 0 ? ctx.moveTo(p.x, p.y) : ctx.lineTo(p.x, p.y));
        ctx.stroke();

        // Noktalar ve etiketler
        points.forEach((p, i) => {
            ctx.beginPath();
            ctx.fillStyle = '#fff';
            ctx.strokeStyle = color || '#2563eb';
            ctx.lineWidth = 2.2;
            ctx.arc(p.x, p.y, 4, 0, Math.PI * 2);
            ctx.fill();
            ctx.stroke();

            if (p.val > 0) {
                ctx.fillStyle = '#0f172a';
                ctx.font = 'bold 10px Segoe UI, sans-serif';
                ctx.textAlign = 'center';
                ctx.fillText(p.val.toFixed(1) + '%', p.x, p.y - 10);
            }
            ctx.fillStyle = '#64748b';
            ctx.font = '10px Segoe UI, sans-serif';
            ctx.textAlign = 'center';
            ctx.fillText(p.label, p.x, h - 14);
        });
    },

    drawBarChart(id, rows, valueKey, color) {
        const c = this.prepCanvas(id, 250);
        if (!c || !rows || !rows.length) return;
        const { ctx, w, h } = c;
        const pad = { top: 26, right: 16, bottom: 38, left: 64 };
        const plotW = w - pad.left - pad.right;
        const plotH = h - pad.top - pad.bottom;

        const values = rows.map(r => Number(r[valueKey] || 0));
        const maxVal = Math.max(1000, Math.ceil(Math.max(...values) * 1.18 / 1000) * 1000);

        ctx.strokeStyle = '#e2e8f0';
        ctx.lineWidth = 1;
        ctx.font = '11px Segoe UI, sans-serif';
        ctx.fillStyle = '#64748b';
        for (let i = 0; i <= 4; i++) {
            const y = pad.top + (plotH * i) / 4;
            const val = Math.round(maxVal * (1 - i / 4));
            ctx.beginPath();
            ctx.moveTo(pad.left, y);
            ctx.lineTo(w - pad.right, y);
            ctx.stroke();
            ctx.textAlign = 'right';
            ctx.fillText((val / 1000).toFixed(val >= 1000 ? 0 : 1) + 'K', pad.left - 8, y + 4);
        }

        const slotW = plotW / rows.length;
        const barW = Math.min(34, slotW * 0.62);
        rows.forEach((r, i) => {
            const val = values[i];
            const barH = (val / maxVal) * plotH;
            const x = pad.left + i * slotW + (slotW - barW) / 2;
            const y = pad.top + plotH - barH;

            ctx.fillStyle = color || '#b8862d';
            ctx.beginPath();
            ctx.roundRect ? ctx.roundRect(x, y, barW, barH, [6, 6, 0, 0]) : ctx.rect(x, y, barW, barH);
            ctx.fill();

            if (val > 0) {
                ctx.fillStyle = '#0f172a';
                ctx.font = 'bold 9.5px Segoe UI, sans-serif';
                ctx.textAlign = 'center';
                ctx.fillText(Math.round(val / 1000) + 'K', x + barW / 2, y - 6);
            }
            ctx.fillStyle = '#64748b';
            ctx.font = '10px Segoe UI, sans-serif';
            ctx.textAlign = 'center';
            ctx.fillText(`${this.ayKisa[(r.ay || 1) - 1]} ${String(r.yil || '').slice(-2)}`, x + barW / 2, h - 14);
        });
    },

    drawHorizontalBars(id, rows) {
        const c = this.prepCanvas(id, Math.max(180, rows.length * 42 + 30));
        if (!c || !rows || !rows.length) return;
        const { ctx, w } = c;
        const leftLabel = 165;
        const rightPad = 120;
        const barMaxW = Math.max(80, w - leftLabel - rightPad);
        const maxVal = Math.max(1, ...rows.map(r => Number(r.toplam_gelir || 0)));
        const palette = ['#b8862d', '#1e3a5f', '#059669', '#6d28d9', '#0f766e'];

        rows.forEach((r, i) => {
            const val = Number(r.toplam_gelir || 0);
            const y = 18 + i * 40;
            const bw = (val / maxVal) * barMaxW;

            ctx.fillStyle = '#0f172a';
            ctx.font = '600 12px Segoe UI, sans-serif';
            ctx.textAlign = 'right';
            ctx.fillText(r.tip_adi || '-', leftLabel - 12, y + 16);

            ctx.fillStyle = '#f1f5f9';
            ctx.fillRect(leftLabel, y + 2, barMaxW, 22);

            ctx.fillStyle = palette[i % palette.length];
            ctx.fillRect(leftLabel, y + 2, bw, 22);

            ctx.fillStyle = '#0f172a';
            ctx.font = 'bold 11.5px Segoe UI, sans-serif';
            ctx.textAlign = 'left';
            ctx.fillText(val.toLocaleString('tr-TR', { maximumFractionDigits: 0 }) + ' TL', leftLabel + barMaxW + 10, y + 16);
        });
    }
};
