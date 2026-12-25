document.addEventListener("DOMContentLoaded", async function () {
    const categoryTabsWrap = document.getElementById("posCategoryTabs");
    const searchInput = document.getElementById("posProductSearch");
    const productGrid = document.getElementById("posProductGrid");
    const customerSelect = document.getElementById("posCustomerSelect");
    const paymentSelect = document.getElementById("posPaymentMethod");
    const cartListEl = document.getElementById("posCartList");
    const cartTotalEl = document.getElementById("posCartTotal");
    const btnCheckout = document.getElementById("btnCheckoutPos");
    const myTodayRevenueEl = document.getElementById("myTodayRevenue");
    const cartInvoiceCodeEl = document.getElementById("cartInvoiceCode");

    let currentKho = null;
    let currentMaNV = null;
    let products = [];
    let cart = [];
    let selectedCat = "all";

    function mapPaymentCode(val) {
        if (val === "Chuyển khoản" || val === "CHUYEN_KHOAN") return "CHUYEN_KHOAN";
        if (val === "Thẻ" || val === "THE") return "THE";
        return "TIEN_MAT";
    }

    function renderCart() {
        if (cart.length === 0) {
            cartListEl.innerHTML = `<div style="font-size: 12.5px; color: #94a3b8; padding: 8px 0;">Chưa có sản phẩm nào</div>`;
            cartTotalEl.innerHTML = `0 <u>đ</u>`;
            return;
        }
        let total = 0;
        cartListEl.innerHTML = cart.map((item, idx) => {
            const lineTotal = item.price * item.qty;
            total += lineTotal;
            return `
                <div class="cart-item-row" style="gap: 8px; align-items: center;">
                    <span style="flex:1;">${DT02.esc(item.name)} × ${item.qty}</span>
                    <div style="display:flex; align-items:center; gap:4px;">
                        <button type="button" class="btn-outline" data-act="dec" data-idx="${idx}" style="padding:1px 6px; font-size:12px;">-</button>
                        <button type="button" class="btn-outline" data-act="inc" data-idx="${idx}" style="padding:1px 6px; font-size:12px;">+</button>
                        <button type="button" class="btn-outline" data-act="rm" data-idx="${idx}" style="padding:1px 6px; font-size:12px; color:#dc2626;">×</button>
                    </div>
                    <span class="cart-item-price">${Number(lineTotal).toLocaleString("vi-VN")} <u>đ</u></span>
                </div>
            `;
        }).join("");
        cartTotalEl.innerHTML = `${Number(total).toLocaleString("vi-VN")} <u>đ</u>`;

        cartListEl.querySelectorAll("button[data-act]").forEach(btn => {
            btn.addEventListener("click", function () {
                const idx = Number(this.dataset.idx);
                const act = this.dataset.act;
                if (act === "inc") cart[idx].qty += 1;
                else if (act === "dec") {
                    cart[idx].qty -= 1;
                    if (cart[idx].qty <= 0) cart.splice(idx, 1);
                } else if (act === "rm") {
                    cart.splice(idx, 1);
                }
                renderCart();
            });
        });
    }

    function renderProducts() {
        const keyword = (searchInput.value || "").trim().toLowerCase();
        const filtered = products.filter(p => {
            const matchCat = selectedCat === "all" || p.tenDanhMuc === selectedCat;
            const matchText = p.maSP.toLowerCase().includes(keyword) || p.tenSP.toLowerCase().includes(keyword);
            return matchCat && matchText;
        });

        if (filtered.length === 0) {
            productGrid.innerHTML = `<div style="grid-column:1/-1; color:#64748b; padding:18px;">Không tìm thấy sản phẩm phù hợp trong kho ${DT02.esc(currentKho || "")}.</div>`;
            return;
        }

        productGrid.innerHTML = filtered.map(p => {
            const ton = Number(p.soLuongTon || 0);
            const lowTag = ton <= 0
                ? `<span class="text-red">Hết hàng</span>`
                : (ton <= 10 ? `<span class="text-red">Sắp hết</span>` : `<span style="color:#16a34a;">Sẵn hàng</span>`);
            return `
                <div class="product-card" data-cat="${DT02.esc(p.tenDanhMuc)}" data-sku="${DT02.esc(p.maSP)}" data-name="${DT02.esc(p.tenSP)}" data-price="${p.giaBan}">
                    <div>
                        <div class="product-img-placeholder" style="font-weight:600; color:#475569; font-size:13px;">${DT02.esc(p.maSP)}</div>
                        <div class="product-name">${DT02.esc(p.tenSP)}</div>
                        <div class="product-meta">${DT02.esc(p.tenDanhMuc)} · ${DT02.esc(p.maSP)} · Còn ${DT02.formatNumber(ton)} · ${lowTag}</div>
                        <div class="product-price">${Number(p.giaBan).toLocaleString("vi-VN")} <u>đ</u></div>
                    </div>
                    <button type="button" class="btn-primary w-100 btn-add-cart" data-sku="${DT02.esc(p.maSP)}" ${p.giaBan <= 0 ? "disabled" : ""}>
                        Thêm vào hóa đơn
                    </button>
                </div>
            `;
        }).join("");

        productGrid.querySelectorAll(".btn-add-cart").forEach(btn => {
            btn.addEventListener("click", function () {
                const sku = this.dataset.sku;
                const prod = products.find(x => x.maSP === sku);
                if (!prod) return;
                const existing = cart.find(i => i.sku === sku);
                if (existing) existing.qty += 1;
                else cart.push({ sku: prod.maSP, name: prod.tenSP, price: prod.giaBan, qty: 1 });
                renderCart();
            });
        });
    }

    function renderCategoryTabs() {
        const cats = [...new Set(products.map(p => p.tenDanhMuc).filter(Boolean))];
        categoryTabsWrap.innerHTML =
            `<button type="button" class="filter-tab active" data-cat="all">Tất cả</button>` +
            cats.map(c => `<button type="button" class="filter-tab" data-cat="${DT02.esc(c)}">${DT02.esc(c)}</button>`).join("");

        categoryTabsWrap.querySelectorAll(".filter-tab").forEach(tab => {
            tab.addEventListener("click", function () {
                categoryTabsWrap.querySelectorAll(".filter-tab").forEach(t => t.classList.remove("active"));
                this.classList.add("active");
                selectedCat = this.getAttribute("data-cat");
                renderProducts();
            });
        });
    }

    async function loadData() {
        try {
            const me = await DT02.me();
            currentMaNV = me.user && me.user.MaNV;
            const warehouses = me.warehouses || [];
            currentKho = warehouses.length > 0 ? warehouses[0].MaKho : null;
            if (cartInvoiceCodeEl) {
                cartInvoiceCodeEl.textContent = currentKho ? `Kho: ${currentKho}` : "Hóa đơn mới";
            }

            const [tonKho, giaBan, khachHang, doanhThu] = await Promise.all([
                DT02.get(currentKho ? `/api/bao-cao/ton-kho?maKho=${encodeURIComponent(currentKho)}` : "/api/bao-cao/ton-kho"),
                DT02.get("/api/danh-muc/gia-ban"),
                DT02.get("/api/danh-muc/khach-hang"),
                DT02.get("/api/bao-cao/doanh-thu-ngay?soNgay=1")
            ]);

            const priceMap = new Map((giaBan || []).map(g => [g.maSP, Number(g.giaBan || 0)]));
            products = (tonKho || []).map(r => ({
                maSP: r.MaSP,
                tenSP: r.TenSP,
                tenDanhMuc: r.TenDanhMuc || "Khác",
                soLuongTon: Number(r.SoLuongTon || 0),
                giaBan: priceMap.get(r.MaSP) || 0
            }));

            renderCategoryTabs();
            renderProducts();

            if (customerSelect && Array.isArray(khachHang) && khachHang.length > 0) {
                customerSelect.innerHTML = khachHang.map(k =>
                    `<option value="${k.maKH}">${DT02.esc(k.hoTen)}${k.soDienThoai ? " (" + DT02.esc(k.soDienThoai) + ")" : ""}</option>`
                ).join("");
            }

            if (myTodayRevenueEl && Array.isArray(doanhThu)) {
                const mine = doanhThu.filter(d => !currentMaNV || d.MaNVBan === currentMaNV);
                const sum = (mine.length ? mine : doanhThu).reduce((acc, d) => acc + Number(d.DoanhThuThuan || 0), 0);
                myTodayRevenueEl.innerHTML = `${sum.toLocaleString("vi-VN")} <u>đ</u>`;
            }
        } catch (err) {
            productGrid.innerHTML = `<div style="grid-column:1/-1; color:#dc2626; padding:18px;">Không tải được dữ liệu bán hàng: ${DT02.esc(err.message)}</div>`;
        }
    }

    searchInput.addEventListener("input", renderProducts);

    btnCheckout.addEventListener("click", async function () {
        if (cart.length === 0) {
            DT02.showToast("Vui lòng chọn ít nhất 1 sản phẩm trước khi thanh toán.", "error");
            return;
        }
        if (!currentKho) {
            DT02.showToast("Tài khoản hiện tại chưa được phân công kho bán hàng.", "error");
            return;
        }
        const maKH = Number(customerSelect.value);
        const hinhThuc = mapPaymentCode(paymentSelect.value);

        btnCheckout.disabled = true;
        btnCheckout.textContent = "Đang xử lý thanh toán...";
        let maHoaDon = null;
        try {
            const created = await DT02.post("/api/ban-hang/hoa-don", { maKho: currentKho, maKH });
            maHoaDon = created.maHoaDon;

            for (const item of cart) {
                await DT02.post(`/api/ban-hang/hoa-don/${maHoaDon}/san-pham`, {
                    maSP: item.sku,
                    soLuong: item.qty
                });
            }

            await DT02.post(`/api/ban-hang/hoa-don/${maHoaDon}/thanh-toan`, {
                hinhThucThanhToan: hinhThuc
            });

            const total = cart.reduce((s, i) => s + i.price * i.qty, 0);
            DT02.showToast(`Thanh toán thành công hóa đơn #${maHoaDon} (${DT02.formatMoney(total)})!`, "success");
            cart = [];
            renderCart();
            await loadData();
        } catch (err) {
            if (maHoaDon) {
                try { await DT02.del(`/api/ban-hang/hoa-don/${maHoaDon}`); } catch (_) {}
            }
        } finally {
            btnCheckout.disabled = false;
            btnCheckout.textContent = "Thanh toán và in hóa đơn";
        }
    });

    renderCart();
    await loadData();
});
