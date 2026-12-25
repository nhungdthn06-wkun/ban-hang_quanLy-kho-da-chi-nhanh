document.addEventListener("DOMContentLoaded", async function () {
    const whFilter = document.getElementById("txWarehouseFilter");
    const typeFilter = document.getElementById("txTypeFilter");
    const fromDate = document.getElementById("txFromDate");
    const toDate = document.getElementById("txToDate");
    const tbody = document.querySelector("#stockTxTable tbody");

    if (fromDate) fromDate.value = "";
    if (toDate) toDate.value = "";

    let transactions = [];

    function render() {
        const kho = whFilter.value;
        const type = typeFilter.value;
        const from = fromDate.value;
        const to = toDate.value;

        const filtered = transactions.filter(tx => {
            if (kho && kho !== "all" && tx.MaKho !== kho) return false;
            if (type && type !== "all" && tx.LoaiGiaoDich !== type) return false;
            const dStr = String(tx.NgayGiaoDich || "").slice(0, 10);
            if (from && dStr && dStr < from) return false;
            if (to && dStr && dStr > to) return false;
            return true;
        });

        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="8" style="text-align:center; color:#64748b; padding:18px;">Không có giao dịch tồn kho khớp bộ lọc.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(tx => {
            const delta = Number(tx.SoLuongThayDoi || 0);
            const deltaCls = delta < 0 ? "text-red" : "text-green";
            const deltaTxt = delta > 0 ? `+${DT02.formatNumber(delta)}` : DT02.formatNumber(delta);
            return `
                <tr>
                    <td>${DT02.formatDateShort(tx.NgayGiaoDich)}</td>
                    <td>${DT02.esc(tx.TenSP)} <small style="color:#64748b;">(${DT02.esc(tx.MaSP)})</small></td>
                    <td>${DT02.esc(tx.MaKho)}</td>
                    <td><span class="badge badge-neutral">${DT02.esc(tx.LoaiGiaoDich)}</span></td>
                    <td class="text-right fw-medium ${deltaCls}">${deltaTxt}</td>
                    <td class="text-right">${DT02.formatNumber(tx.SoDuSau)}</td>
                    <td style="padding-left: 14px;">${DT02.esc(tx.MaChungTu || "—")}</td>
                    <td>${DT02.esc(tx.NguoiThucHien || ("NV #" + tx.MaNVThucHien))}</td>
                </tr>
            `;
        }).join("");
    }

    [whFilter, typeFilter, fromDate, toDate].forEach(el => el?.addEventListener("change", render));

    try {
        const [me, list] = await Promise.all([
            DT02.me(),
            DT02.get("/api/bao-cao/lich-su-nhap-xuat")
        ]);
        transactions = list || [];

        const warehouses = me.warehouses || [];
        if (whFilter && warehouses.length > 0) {
            whFilter.innerHTML =
                `<option value="all">Tất cả kho trong phạm vi</option>` +
                warehouses.map(w => `<option value="${DT02.esc(w.MaKho)}">${DT02.esc(w.MaKho)} – ${DT02.esc(w.TenKho)}</option>`).join("");
        }

        const types = [...new Set(transactions.map(t => t.LoaiGiaoDich).filter(Boolean))];
        if (typeFilter && types.length > 0) {
            typeFilter.innerHTML =
                `<option value="all">Tất cả</option>` +
                types.map(t => `<option value="${DT02.esc(t)}">${DT02.esc(t)}</option>`).join("");
        }
        render();
    } catch (err) {
        tbody.innerHTML = `<tr><td colspan="8" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
    }
});
