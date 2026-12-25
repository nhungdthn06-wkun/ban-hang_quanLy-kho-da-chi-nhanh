document.addEventListener("DOMContentLoaded", async function () {
    const searchInput = document.getElementById("priceSearchInput");
    const dateInput = document.getElementById("priceDateInput");
    const tbody = document.querySelector("#priceTable tbody");

    if (dateInput) {
        dateInput.value = new Date().toISOString().slice(0, 10);
    }

    let rowsData = [];

    function render() {
        const keyword = (searchInput.value || "").trim().toLowerCase();
        const filtered = rowsData.filter(r => {
            const text = `${r.maSP} ${r.tenSP} ${r.tenDanhMuc}`.toLowerCase();
            return !keyword || text.includes(keyword);
        });

        if (filtered.length === 0) {
            tbody.innerHTML = `<tr><td colspan="5" style="text-align:center; padding:18px; color:#64748b;">Không tìm thấy sản phẩm khớp điều kiện.</td></tr>`;
            return;
        }

        tbody.innerHTML = filtered.map(r => `
            <tr class="clickable-row" data-sku="${DT02.esc(r.maSP)}" title="Bấm để tra giá tại ngày đã chọn (Temporal Table)">
                <td class="fw-medium">${DT02.esc(r.maSP)}</td>
                <td>${DT02.esc(r.tenSP)}</td>
                <td>${DT02.esc(r.tenDanhMuc)}</td>
                <td class="text-right fw-medium">${r.giaBan != null ? Number(r.giaBan).toLocaleString("vi-VN") + " <u>đ</u>" : "Chưa có giá"}</td>
                <td style="padding-left: 16px;">${r.apDungTu ? DT02.formatDate(r.apDungTu) : "Hiện hành"}</td>
            </tr>
        `).join("");

        tbody.querySelectorAll("tr[data-sku]").forEach(tr => {
            tr.addEventListener("click", async function () {
                const sku = this.dataset.sku;
                const dVal = dateInput && dateInput.value ? `${dateInput.value}T23:59:59Z` : new Date().toISOString();
                try {
                    const res = await DT02.get(`/api/danh-muc/gia-ban/${encodeURIComponent(sku)}/tai-thoi-diem?atUtc=${encodeURIComponent(dVal)}`);
                    if (!res || res.length === 0) {
                        DT02.showToast(`Không có bản ghi giá cho ${sku} tại thời điểm ${dateInput.value}.`, "error");
                    } else {
                        const g = res[0];
                        DT02.showToast(`Giá ${sku} tại ${dateInput.value}: ${DT02.formatMoney(g.GiaBan)} (áp dụng từ ${DT02.formatDate(g.ApDungTuUTC)})`, "success");
                    }
                } catch (_) {}
            });
        });
    }

    async function loadPrices() {
        try {
            const [spList, dmList, gbList] = await Promise.all([
                DT02.get("/api/danh-muc/san-pham"),
                DT02.get("/api/danh-muc/danh-muc-sp"),
                DT02.get("/api/danh-muc/gia-ban")
            ]);
            const dmMap = new Map((dmList || []).map(d => [d.maDanhMuc, d.tenDanhMuc]));
            const gbMap = new Map((gbList || []).map(g => [g.maSP, g.giaBan]));
            rowsData = (spList || []).map(sp => ({
                maSP: sp.maSP,
                tenSP: sp.tenSP,
                tenDanhMuc: dmMap.get(sp.maDanhMuc) || ("DM #" + sp.maDanhMuc),
                giaBan: gbMap.has(sp.maSP) ? gbMap.get(sp.maSP) : null,
                apDungTu: null
            }));
            render();
        } catch (err) {
            tbody.innerHTML = `<tr><td colspan="5" style="color:#dc2626; padding:18px;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    searchInput.addEventListener("input", render);
    if (dateInput) {
        dateInput.addEventListener("change", () => {
            DT02.showToast("Bấm vào bất kỳ dòng sản phẩm nào để tra giá chính xác tại ngày đã chọn (Temporal Table).", "success");
        });
    }

    await loadPrices();
});
