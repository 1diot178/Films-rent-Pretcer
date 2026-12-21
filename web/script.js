const form = document.getElementById('booking-form');
const customerSelect = document.getElementById('customer');
const copySelect = document.getElementById('copy');
const daysSelect = document.getElementById('days');
const tbody = document.getElementById('rentals-body');
const searchInput = document.getElementById('search');
const alertBox = document.getElementById('overdue-alert');
const submitButton = form.querySelector('button');
const tableWrap = document.querySelector('.table-wrap');

const message = document.createElement('p');
message.className = 'form-message';
message.setAttribute('role', 'status');
form.querySelector('h2').after(message);

const emptyState = document.createElement('p');
emptyState.className = 'empty-state';
emptyState.textContent = 'Ничего не найдено';
emptyState.style.display = 'none';
tableWrap.after(emptyState);

function formatDate(date) {
    const day = String(date.getDate()).padStart(2, '0');
    const month = String(date.getMonth() + 1).padStart(2, '0');
    return `${day}.${month}.${date.getFullYear()}`;
}

function parseDate(text) {
    const [day, month, year] = text.split('.').map(Number);
    return new Date(year, month - 1, day);
}

function startOfToday() {
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    return today;
}

function plural(n) {
    const last = n % 10;
    const lastTwo = n % 100;
    if (last === 1 && lastTwo !== 11) return 'выдача';
    if (last >= 2 && last <= 4 && (lastTwo < 10 || lastTwo >= 20)) return 'выдачи';
    return 'выдач';
}

function refreshRow(row) {
    const due = parseDate(row.cells[3].textContent.trim());
    const late = due < startOfToday();
    const badge = row.querySelector('.badge');
    row.classList.toggle('is-late', late);
    badge.className = 'badge ' + (late ? 'badge--late' : 'badge--ok');
    badge.textContent = late ? 'Просрочено' : 'На руках';
}

function updateCounter() {
    const count = tbody.querySelectorAll('tr.is-late').length;
    alertBox.textContent = `Просрочено: ${count} ${plural(count)}`;
}

function applyFilter() {
    const query = searchInput.value.trim().toLowerCase();
    let visible = 0;
    Array.from(tbody.rows).forEach((row) => {
        const match = row.textContent.toLowerCase().includes(query);
        row.style.display = match ? '' : 'none';
        if (match) visible++;
    });
    emptyState.style.display = visible === 0 ? 'block' : 'none';
}

function setMessage(text, type) {
    message.textContent = text;
    message.className = 'form-message form-message--' + type;
    message.style.display = text ? 'block' : 'none';
}

function showError(select, text) {
    select.classList.add('is-invalid');
    select.setAttribute('aria-invalid', 'true');
    let error = select.parentElement.querySelector('.field-error');
    if (!error) {
        error = document.createElement('p');
        error.className = 'field-error';
        select.after(error);
    }
    error.textContent = text;
}

function clearError(select) {
    select.classList.remove('is-invalid');
    select.removeAttribute('aria-invalid');
    const error = select.parentElement.querySelector('.field-error');
    if (error) error.remove();
}

function createRow(customer, title, code, dueDate) {
    const row = document.createElement('tr');
    const values = [
        ['Клиент', customer],
        ['Фильм', title],
        ['Диск', code],
        ['Вернуть до', formatDate(dueDate)]
    ];
    values.forEach(([label, text]) => {
        const cell = document.createElement('td');
        cell.dataset.label = label;
        cell.textContent = text;
        row.append(cell);
    });
    const statusCell = document.createElement('td');
    statusCell.dataset.label = 'Статус';
    const badge = document.createElement('span');
    badge.className = 'badge';
    statusCell.append(badge);
    row.append(statusCell);
    row.classList.add('is-new');
    return row;
}

function checkFreeCopies() {
    const hasFree = copySelect.options.length > 1;
    submitButton.disabled = !hasFree;
    if (!hasFree) setMessage('Свободных дисков не осталось', 'error');
}

searchInput.addEventListener('input', applyFilter);

[customerSelect, copySelect].forEach((select) => {
    select.addEventListener('change', () => clearError(select));
});

form.addEventListener('submit', (event) => {
    event.preventDefault();
    clearError(customerSelect);
    clearError(copySelect);
    setMessage('', 'error');

    let valid = true;
    if (!customerSelect.value) {
        showError(customerSelect, 'Выберите клиента');
        valid = false;
    }
    if (!copySelect.value) {
        showError(copySelect, 'Выберите свободный диск');
        valid = false;
    }
    if (!valid) {
        setMessage('Заполните обязательные поля', 'error');
        return;
    }

    const customer = customerSelect.value;
    const [title, code] = copySelect.value.split(' · ');
    const dueDate = startOfToday();
    dueDate.setDate(dueDate.getDate() + Number(daysSelect.value));

    const row = createRow(customer, title, code, dueDate);
    tbody.append(row);
    refreshRow(row);
    copySelect.selectedOptions[0].remove();
    applyFilter();
    updateCounter();

    customerSelect.value = '';
    copySelect.value = '';
    daysSelect.value = '7';
    setMessage(`Бронь оформлена: ${title}, ${code}. Вернуть до ${formatDate(dueDate)}`, 'success');
    checkFreeCopies();
});

Array.from(tbody.rows).forEach(refreshRow);
updateCounter();
checkFreeCopies();
