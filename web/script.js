const form = document.getElementById('booking-form');
const customerSelect = document.getElementById('customer');
const copySelect = document.getElementById('copies');
const daysSelect = document.getElementById('days');
const tbody = document.getElementById('rentals-body');
const searchInput = document.getElementById('search');
const alertBox = document.getElementById('overdue-alert');
const submitButton = form.querySelector('button');


const message = document.createElement('p');
message.className = 'form-message';
message.setAttribute('role', 'status');
form.querySelector('h2').after(message);

const emptyState = document.querySelector('.empty-state');

function formatDate(date) {
    const day = String(date.getDate()).padStart(2, '0');
    const month = String(date.getMonth() + 1).padStart(2, '0');
    return `${day}.${month}.${date.getFullYear()}`;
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

function refreshRow(row, date, due) {
    const late = due < date;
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
        row.hidden = !match;
        if (match) visible++;
    });
    emptyState.hidden = visible !== 0;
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

    return row;
}

const clientById = id => customers.find(c => c.customer_id === id);
const copyById = id => copies.find(c => c.copy_id === id);
const title = copy => movies.find(m => m.movie_id === copy.movie_id).title;
const describe = copy => title(copy) + ' · ' + copy.inventory_code;
const iso = date => formatDate(date).split('.').reverse().join('-');

function available(copy, today) {
    return copy.condition !== 'damaged' && !booking_items.some(item =>
        item.copy_id === copy.copy_id && (!item.returned_at || item.returned_at > today));
}

function renderChoices() {
    const today = iso(startOfToday());
    copySelect.replaceChildren();
    for (const copy of copies.filter(c => available(c, today))) {
        const label = document.createElement('label');
        const input = document.createElement('input');
        input.type = 'checkbox';
        input.name = 'copy';
        input.value = copy.copy_id;
        label.append(input, describe(copy));
        copySelect.append(label);
    }
    submitButton.disabled = !copySelect.childElementCount;
    if (submitButton.disabled) copySelect.textContent = 'Свободных дисков не осталось';
}

function renderRows(controlDate = null, newId = null) {
    const body = controlDate ? document.querySelector('#history') : tbody;
    const rows = booking_items.map(item => ({
        booking: bookings.find(b => b.booking_id === item.booking_id),
        copy: copyById(item.copy_id),
        returned: item.returned_at
    })).filter(({booking, returned}) => controlDate
        ? booking.booked_at <= controlDate && (!returned || returned > controlDate)
        : returned === null);
    rows.sort((a, b) => a.booking.due_date.localeCompare(b.booking.due_date)
        || a.booking.booking_id - b.booking.booking_id || b.copy.copy_id - a.copy.copy_id);

    body.replaceChildren();
    for (const {booking, copy} of rows) {
        const {booking_id, customer_id, due_date} = booking;
        const row = createRow(clientById(customer_id).full_name, title(copy),
            copy.inventory_code, new Date(due_date + 'T00:00:00'));
        const number = document.createElement('small');
        number.textContent = 'Бронь №' + booking_id;
        row.cells[0].append(number);
        row.classList.toggle('is-new', booking_id === newId);
        refreshRow(row, controlDate || iso(startOfToday()), due_date);
        if (controlDate) {
            // Разность календарных дат в UTC не зависит от перевода часов.
            const days = Math.max(0, (Date.parse(controlDate) - Date.parse(due_date)) / 86400000);
            const cell = row.insertCell(4);
            cell.dataset.label = 'Дней просрочки';
            cell.textContent = days;
        }
        body.append(row);
    }
    if (controlDate) {
        document.querySelector('#summary').textContent =
            'Выдано и не возвращено на эту дату — ' + rows.length +
            '. Просрочено — ' + body.querySelectorAll('.is-late').length + '.';
    } else {
        updateCounter();
        applyFilter();
    }
}

function createBooking(customer_id, ids, days) {
    const date = startOfToday();
    const booked_at = iso(date);
    if (!clientById(customer_id)) return {error: 'Выберите клиента'};
    if (!ids.length) return {error: 'Выберите хотя бы один диск'};
    if (new Set(ids).size !== ids.length) return {error: 'Диск указан дважды'};
    if (![3, 7, 14].includes(days)) return {error: 'Выберите срок проката'};
    const selected = ids.map(copyById);
    for (const copy of selected) {
        if (!copy) return {error: 'Экземпляр не найден'};
        if (!available(copy, booked_at)) return {error: copy.inventory_code + ' недоступен'};
    }

    date.setDate(date.getDate() + days);
    const booking_id = Math.max(0, ...bookings.map(b => b.booking_id)) + 1;
    const booking = {booking_id, customer_id, employee_id: 2, booked_at, due_date: iso(date)};
    const items = ids.map(copy_id => ({booking_id, copy_id, returned_at: null}));
    bookings.push(booking);
    booking_items.push(...items);
    return {booking, selected};
}

form.addEventListener('submit', event => {
    event.preventDefault();
    clearError(customerSelect);
    clearError(copySelect);
    const ids = new FormData(form).getAll('copy').map(Number);
    const result = createBooking(Number(customerSelect.value), ids, Number(daysSelect.value));
    if (result.error) {
        if (!customerSelect.value) showError(customerSelect, 'Выберите клиента');
        if (!ids.length) showError(copySelect, 'Выберите хотя бы один диск');
        setMessage(result.error, 'error');
        return;
    }
    const {booking, selected} = result;
    setMessage('Бронь №' + booking.booking_id + ' · ' + clientById(booking.customer_id).full_name
        + '. ' + selected.map(describe).join(', ') + '. Вернуть до ' +
        booking.due_date.split('-').reverse().join('.'), 'success');
    form.reset();
    renderChoices();
    searchInput.value = '';
    renderRows(null, booking.booking_id);
});

for (const field of [customerSelect, copySelect]) {
    field.addEventListener('change', () => {
        clearError(field);
        if (message.classList.contains('form-message--error')) {
            setMessage('', 'error');
        }
    });
}
searchInput.addEventListener('input', applyFilter);
document.querySelector('#clear-search').addEventListener('click', () => {
    searchInput.value = '';
    applyFilter();
    searchInput.focus();
});
for (const c of customers) customerSelect.add(new Option(c.full_name, c.customer_id));
renderChoices();
renderRows();
// Исторический снимок seed не меняется при оформлении локальных броней.
renderRows(document.querySelector('#report time').dateTime);
