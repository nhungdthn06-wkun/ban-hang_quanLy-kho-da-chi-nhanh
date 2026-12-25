document.addEventListener("DOMContentLoaded", async function () {
    const currentTbody = document.querySelector("#currentPriceTable tbody");
    const historyTitle = document.getElementById("priceHistoryTitle");
    const historyTbody = document.querySelector("#priceHistoryTable tbody");
    const productSelect = document.getElementById("priceProductSelect");
    const newPriceInput = document.getElementById("newPriceInput");
    const effectiveDateInput = document.getElementById("effectiveDateInput");
    const btnSaveNewPrice = document.getElementById("btnSaveNewPrice");

    if (effectiveDateInput) {
        effectiveDateInput.value = new Date().toISOString().slice(0, 10);
    }

    let products = [];
    let prices = [];
    let selectedSku = null;

    function formatUtcDate(val) {
        if (!val) return "—";
        const s = String(val);
        if (s.startsWith("9999")) return "Hiện tại";
        return DT02.formatDate(val);
    }

    async function loadHistory(sku) {
        selectedSku = sku;
        historyTitle.textContent = `Lịch sử giá (Temporal Table) – ${sku}`;
        historyTbody.innerHTML = `<tr><td colspan="4" style="color:#64748b;">Đang tải lịch sử...</td></tr>`;
        try {
            const list = await DT02.get(`/api/danh-muc/gia-ban/${encodeURIComponent(sku)}/lich-su`);
            if (!list || list.length === 0) {
                historyTbody.innerHTML = `<tr><td colspan="4" style="color:#64748b;">Chưa có lịch sử giá cho ${DT02.esc(sku)}.</td></tr>`;
                return;
            }
            historyTbody.innerHTML = list.map(item => `
                <tr>
                    <td>${formatUtcDate(item.ApDungTuUTC)}</td>
                    <td>${formatUtcDate(item.ApDungDenUTC)}</td>
                    <td class="text-right fw-medium">${Number(item.GiaBan || 0).toLocaleString("vi-VN")} <u>đ</u></td>
                    <td style="padding-left: 12px;">${DT02.esc(item.TenNguoiCapNhat || ("NV #" + item.NguoiCapNhat))}</td>
                </tr>
            `).join("");
        } catch (err) {
            historyTbody.innerHTML = `<tr><td colspan="4" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    async function loadCurrentPrices() {
        try {
            const [spList, gbList] = await Promise.all([
                DT02.get("/api/danh-muc/san-pham"),
                DT02.get("/api/danh-muc/gia-ban")
            ]);
            products = spList || [];
            prices = gbList || [];
            const nameMap = new Map(products.map(p => [p.maSP, p.tenSP]));
            const priceMap = new Map(prices.map(g => [g.maSP, g]));

            productSelect.innerHTML = products.map(p =>
                `<option value="${DT02.esc(p.maSP)}">${DT02.esc(p.maSP)} – ${DT02.esc(p.tenSP)}</option>`
            ).join("");

            if (!selectedSku && products.length > 0) {
                selectedSku = products[0].maSP;
            }
            if (selectedSku) productSelect.value = selectedSku;

            currentTbody.innerHTML = products.map(p => {
                const gb = priceMap.get(p.maSP);
                return `
                    <tr class="clickable-row ${p.maSP === selectedSku ? "selected-row" : ""}" data-sku="${DT02.esc(p.maSP)}">
                        <td class="fw-medium">${DT02.esc(p.maSP)}</td>
                        <td>${DT02.esc(nameMap.get(p.maSP) || p.tenSP)}</td>
                        <td class="text-right fw-medium">${gb ? Number(gb.giaBan).toLocaleString("vi-VN") + " <u>đ</u>" : "Chưa đặt"}</td>
                        <td style="padding-left: 14px;">${gb ? "NV #" + gb.nguoiCapNhat : "—"}</td>
                    </tr>
                `;
            }).join("");

            currentTbody.querySelectorAll("tr[data-sku]").forEach(row => {
                row.addEventListener("click", function () {
                    currentTbody.querySelectorAll("tr").forEach(r => r.classList.remove("selected-row"));
                    this.classList.add("selected-row");
                    const sku = this.dataset.sku;
                    productSelect.value = sku;
                    loadHistory(sku);
                });
            });

            if (selectedSku) await loadHistory(selectedSku);
        } catch (err) {
            currentTbody.innerHTML = `<tr><td colspan="4" style="color:#dc2626;">${DT02.esc(err.message)}</td></tr>`;
        }
    }

    productSelect.addEventListener("change", function () {
        const sku = this.value;
        currentTbody.querySelectorAll("tr").forEach(r => r.classList.toggle("selected-row", r.dataset.sku === sku));
        loadHistory(sku);
    });

    btnSaveNewPrice.addEventListener("click", async function () {
        const maSP = productSelect.value;
        const giaBan = Number(newPriceInput.value);
        if (!maSP || !giaBan || giaBan <= 0) {
            DT02.showToast("Vui lòng chọn sản phẩm và nhập giá bán mới > 0!", "error");
            return;
        }
        try {
            await DT02.put("/api/danh-muc/gia-ban", { maSP, giaBan });
            DT02.showToast(`Đã cập nhật giá mới ${DT02.formatMoney(giaBan)} cho ${maSP} (Temporal Table đã lưu lịch sử)!`, "success");
            newPriceInput.value = "";
            selectedSku = maSP;
            await loadCurrentPrices();
        } catch (_) {}
    });

    await loadCurrentPrices();
});
