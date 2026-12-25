document.addEventListener("DOMContentLoaded", async function () {
    const searchInput = document.getElementById("stockPriceSearchInput");
    const tbody = document.querySelector("#stockPriceTable tbody");
    const subtitle = document.querySelector(".page-title-group p");

    let rowsData = [];

    function render() {
        const keyword = (searchInput.value || "").trim().toLowerCase();
        const filtered = rowsData.filter(r => {
            const text = `${r.maSP} ${r.tenSP} ${r.tenDanhMuc} ${r.maKho}`.toLowerCase();
            return !keyword || text.includes(keyword);
        });

        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="6" style="text-align:center; padding:18px; color:#64748b;">Không có dữ liệu tồn kho khớp tìm kiếm.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(r => {
            const ton = Number(r.soLuongTon || 0);
            const badge = ton <= 0
                ? `<span class="badge badge-danger">Hết hàng</span>`
                : (ton <= 10 ? `<span class="badge badge-danger">Sắp hết</span>` : `<span class="badge badge-success">Còn hàng</span>`);
            return `
                <tr>
                    <td class="fw-medium">${DT02.esc(r.maSP)}</td>
                    <td>${DT02.esc(r.tenSP)} <small style="color:#64748b;">(${DT02.esc(r.maKho)})</small></td>
                    <td>${DT02.esc(r.tenDanhMuc)}</td>
                    <td class="text-right fw-medium">${Number(r.giaBan || 0).toLocaleString("vi-VN")} <u>đ</u></td>
                    <td class="text-right">${DT02.formatNumber(ton)}</td>
                    <td style="padding-left: 16px;">${badge}</td>
                </tr>
            `;
        }).join("");
    }

    searchInput.addEventListener("input", render);

    try {
        const [me, tonKho, giaBan] = await Promise.all([
            DT02.me(),
            DT02.get("/api/bao-cao/ton-kho"),
            DT02.get("/api/danh-muc/gia-ban")
        ]);
        if (subtitle && me.warehouses && me.warehouses.length > 0) {
            subtitle.textContent = "Chỉ xem. Phạm vi kho: " + me.warehouses.map(w => w.TenKho || w.MaKho).join(", ");
        }
        const priceMap = new Map((giaBan || []).map(g => [g.maSP, g.giaBan]));
        rowsData = (tonKho || []).map(t => ({
            maKho: t.MaKho,
            maSP: t.MaSP,
            tenSP: t.TenSP,
            tenDanhMuc: t.TenDanhMuc || "—",
            soLuongTon: t.SoLuongTon,
            giaBan: priceMap.get(t.MaSP) || 0
        }));
        render();
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="6" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
    }
});
