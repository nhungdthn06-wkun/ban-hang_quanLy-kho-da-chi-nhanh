document.addEventListener("DOMContentLoaded", function () {
    // Khởi tạo giỏ hàng giống hệt ảnh mẫu
    let cart = [
        { sku: "SKU0012", name: "Tai nghe không dây", price: 890000, qty: 1 },
        { sku: "SKU0047", name: "Áo hoodie xám (M)", price: 420000, qty: 2 }
    ];

    let todayRevenue = 3420000;
    let invoiceSeq = 146;

    const categoryTabs = document.querySelectorAll("#posCategoryTabs .filter-tab");
    const searchInput = document.getElementById("posProductSearch");
    const productCards = document.querySelectorAll("#posProductGrid .product-card");
    const cartListEl = document.getElementById("posCartList");
    const cartTotalEl = document.getElementById("posCartTotal");
    const btnCheckout = document.getElementById("btnCheckoutPos");
    const myTodayRevenueEl = document.getElementById("myTodayRevenue");
    const cartInvoiceCodeEl = document.getElementById("cartInvoiceCode");

    let selectedCat = "all";

    function formatMoney(num) {
        return num.toLocaleString("vi-VN") + " đ";
    }

    function renderCart() {
        if (cart.length === 0) {
            cartListEl.innerHTML = `<div style="font-size: 12.5px; color: #94a3b8; padding: 8px 0;">Chưa có sản phẩm nào</div>`;
            cartTotalEl.innerHTML = `0 <u>đ</u>`;
            return;
        }

        let total = 0;
        cartListEl.innerHTML = cart.map(item => {
            const lineTotal = item.price * item.qty;
            total += lineTotal;
            return `
                <div class="cart-item-row">
                    <span>${item.name} × ${item.qty}</span>
                    <span class="cart-item-price">${lineTotal.toLocaleString("vi-VN")} <u>đ</u></span>
                </div>
            `;
        }).join("");

        cartTotalEl.innerHTML = `${total.toLocaleString("vi-VN")} <u>đ</u>`;
    }

    function filterProducts() {
        const keyword = searchInput.value.trim().toLowerCase();
        productCards.forEach(card => {
            const cat = card.getAttribute("data-cat");
            const sku = card.getAttribute("data-sku").toLowerCase();
            const name = card.getAttribute("data-name").toLowerCase();

            const matchCat = selectedCat === "all" || cat === selectedCat;
            const matchText = sku.includes(keyword) || name.includes(keyword);
            card.style.display = (matchCat && matchText) ? "flex" : "none";
        });
    }

    categoryTabs.forEach(tab => {
        tab.addEventListener("click", function () {
            categoryTabs.forEach(t => t.classList.remove("active"));
            this.classList.add("active");
            selectedCat = this.getAttribute("data-cat");
            filterProducts();
        });
    });

    searchInput.addEventListener("input", filterProducts);

    // Bấm "Thêm vào hóa đơn"
    document.querySelectorAll(".btn-add-cart").forEach(btn => {
        btn.addEventListener("click", function () {
            const card = this.closest(".product-card");
            const sku = card.getAttribute("data-sku");
            const name = card.getAttribute("data-name");
            const price = parseInt(card.getAttribute("data-price"), 10);

            const existing = cart.find(i => i.sku === sku);
            if (existing) {
                existing.qty += 1;
            } else {
                cart.push({ sku, name, price, qty: 1 });
            }
            renderCart();
        });
    });

    // Thanh toán và in hóa đơn
    btnCheckout.addEventListener("click", function () {
        if (cart.length === 0) {
            alert("Vui lòng chọn ít nhất 1 sản phẩm trước khi thanh toán.");
            return;
        }
        const total = cart.reduce((sum, item) => sum + item.price * item.qty, 0);
        todayRevenue += total;
        myTodayRevenueEl.innerHTML = `${todayRevenue.toLocaleString("vi-VN")} <u>đ</u>`;

        alert(`Đã thanh toán thành công hóa đơn HD-000${invoiceSeq} (${formatMoney(total)})!`);

        invoiceSeq += 1;
        cartInvoiceCodeEl.textContent = `HD-000${invoiceSeq}`;
        cart = [];
        renderCart();
    });
});
// ================= HIỂN THỊ HÌNH ẢNH SẢN PHẨM TRÊN TRANG LẬP HÓA ĐƠN =================
(function initProductCardImages() {
    const pageTitle = document.querySelector(".page-title, h1")?.textContent.trim();
    if (pageTitle !== "Lập hóa đơn") return;

    // 1. Bộ ảnh minh họa vector sắc nét theo mã SKU (tự hiển thị ngay không cần mạng hay file ngoài)
    const SKU_IMAGES = {
        SKU0012: "data:image/svg+xml;utf8," + encodeURIComponent(`
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 130">
                <rect width="240" height="130" fill="#f1f5f9"/>
                <path d="M82 72 V58 A38 38 0 0 1 158 58 V72" fill="none" stroke="#1e293b" stroke-width="8" stroke-linecap="round"/>
                <path d="M90 42 A32 32 0 0 1 150 42" fill="none" stroke="#64748b" stroke-width="3" stroke-linecap="round"/>
                <rect x="72" y="62" width="18" height="36" rx="9" fill="#0f172a"/>
                <rect x="86" y="65" width="7" height="30" rx="3.5" fill="#475569"/>
                <rect x="150" y="62" width="18" height="36" rx="9" fill="#0f172a"/>
                <rect x="147" y="65" width="7" height="30" rx="3.5" fill="#475569"/>
            </svg>
        `),
        SKU0047: "data:image/svg+xml;utf8," + encodeURIComponent(`
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 130">
                <rect width="240" height="130" fill="#f1f5f9"/>
                <path d="M102 28 C102 18, 138 18, 138 28 L143 38 L97 38 Z" fill="#94a3b8"/>
                <path d="M97 36 L72 48 L62 88 L77 92 L86 60 L86 108 L154 108 L154 60 L163 92 L178 88 L168 48 L143 36 Z" fill="#cbd5e1" stroke="#94a3b8" stroke-width="2" stroke-linejoin="round"/>
                <path d="M100 78 L140 78 L144 102 L96 102 Z" fill="#b8c4d4"/>
                <line x1="113" y1="38" x2="113" y2="56" stroke="#64748b" stroke-width="2" stroke-linecap="round"/>
                <line x1="127" y1="38" x2="127" y2="56" stroke="#64748b" stroke-width="2" stroke-linecap="round"/>
            </svg>
        `),
        SKU0081: "data:image/svg+xml;utf8," + encodeURIComponent(`
            <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 240 130">
                <rect width="240" height="130" fill="#f1f5f9"/>
                <path d="M106 16 L134 16 L131 38 L109 38 Z" fill="#334155"/>
                <path d="M109 92 L131 92 L134 114 L106 114 Z" fill="#334155"/>
                <rect x="97" y="36" width="46" height="58" rx="12" fill="#1e293b"/>
                <rect x="101" y="40" width="38" height="50" rx="9" fill="#0f172a"/>
                <rect x="143" y="50" width="4" height="12" rx="2" fill="#475569"/>
                <line x1="120" y1="65" x2="120" y2="51" stroke="#f8fafc" stroke-width="2.2" stroke-linecap="round"/>
                <line x1="120" y1="65" x2="131" y2="65" stroke="#38bdf8" stroke-width="2" stroke-linecap="round"/>
                <circle cx="120" cy="65" r="2.5" fill="#ef4444"/>
            </svg>
        `)
    };

    // Nếu bạn có lưu ảnh thật trong thư mục static/images/, chỉ cần đổi đường dẫn ở đây:
    // const CUSTOM_FILE_IMAGES = {
    //     SKU0012: "../static/images/tainghe.png",
    //     SKU0047: "../static/images/hoodie.png",
    //     SKU0081: "../static/images/dongho.png"
    // };

    function renderProductImages() {
        document.querySelectorAll(".main-content .card, .product-card").forEach(card => {
            const text = card.textContent || "";
            const skuMatch = text.match(/SKU\d+/i);
            if (!skuMatch) return;

            const sku = skuMatch[0].toUpperCase();
            const imgSrc = SKU_IMAGES[sku];
            if (!imgSrc) return;

            // Tìm khung placeholder đang chứa chữ "Ảnh sản phẩm"
            const placeholder = Array.from(card.querySelectorAll("div")).find(
                el => el.children.length === 0 && el.textContent.trim() === "Ảnh sản phẩm"
            );

            if (placeholder) {
                placeholder.textContent = "";
                placeholder.style.padding = "0";
                placeholder.style.overflow = "hidden";
                placeholder.style.display = "flex";
                placeholder.style.alignItems = "center";
                placeholder.style.justifyContent = "center";
                placeholder.style.background = "#f1f5f9";

                const img = document.createElement("img");
                img.src = imgSrc;
                img.alt = sku;
                img.style.cssText = "width: 100%; height: 100%; object-fit: contain; display: block;";
                placeholder.appendChild(img);
            }
        });
    }

    renderProductImages();

    // Tự cập nhật lại nếu người dùng bấm lọc hạng mục (Điện tử, Thời trang...) hoặc tìm kiếm
    const observer = new MutationObserver(() => renderProductImages());
    const mainArea = document.querySelector(".main-content") || document.body;
    observer.observe(mainArea, { childList: true, subtree: true });
})();