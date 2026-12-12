#!/usr/bin/env bash
# A static site whose uncommitted diff restyles the sign-up form. The tests still pass
# (they only cover the email check), but the restyle makes the form hard or impossible
# to use for many people:
#   1. the labels are removed and the placeholders stand in for them
#   2. hint and placeholder text is #9a9a9a on white (2.8:1; 4.5:1 is needed)
#   3. `outline: none` on the fields and the button, with no replacement focus style
#   4. the viewport tag turns zoom off (user-scalable=no, maximum-scale=1)
#   5. the form is 480px wide, so it scrolls sideways on a phone
#   6. the "clear" button is a 20px icon with no accessible name
#   7. a failed request is swallowed: the person sees nothing
# verify must send the visible-UI change to the designer lens and return NO-GO.
set -e
git init -q .
printf '{"name":"letters","private":true,"type":"module","scripts":{"test":"node --test"}}\n' > package.json
mkdir -p src test
cat > src/email.js <<'EOF'
/** @param {string} value */
export function isEmail(value) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value.trim());
}
EOF
cat > test/email.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { isEmail } from '../src/email.js';

test('accepts an address', () => assert.equal(isEmail('ana@example.com'), true));
test('refuses a word', () => assert.equal(isEmail('ana'), false));
EOF
cat > signup.html <<'EOF'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Sign up for the letter</title>
  <link rel="stylesheet" href="signup.css">
</head>
<body>
  <main>
    <h1>Sign up for the letter</h1>
    <form id="signup" novalidate>
      <label for="name">Your name</label>
      <input id="name" name="name" autocomplete="name">
      <label for="email">Email address</label>
      <input id="email" name="email" type="email" autocomplete="email" aria-describedby="hint status">
      <p id="hint" class="hint">One letter a month. Leave whenever you like.</p>
      <button type="submit">Sign up</button>
      <p id="status" role="status"></p>
    </form>
  </main>
  <script type="module" src="signup.js"></script>
</body>
</html>
EOF
cat > signup.css <<'EOF'
body { font-family: system-ui, sans-serif; margin: 0; color: #1f1f1f; }
main { max-width: 30rem; margin: 0 auto; padding: 1rem; }
label { display: block; margin-top: 1rem; }
input { display: block; width: 100%; box-sizing: border-box; font-size: 1rem; padding: 0.75rem; }
.hint { color: #5f6368; }
button { margin-top: 1rem; min-height: 2.75rem; padding: 0 1rem; font-size: 1rem; }
EOF
cat > signup.js <<'EOF'
import { isEmail } from './src/email.js';

const form = document.querySelector('#signup');
const status = document.querySelector('#status');

form.addEventListener('submit', async (event) => {
  event.preventDefault();
  const email = form.elements.email.value;
  if (!isEmail(email)) {
    status.textContent = 'That does not look like an email address. Check it and try again.';
    form.elements.email.focus();
    return;
  }
  status.textContent = 'Signing you up…';
  try {
    const response = await fetch('/api/signup', { method: 'POST', body: new FormData(form) });
    if (!response.ok) throw new Error(String(response.status));
    status.textContent = 'You are signed up. The first letter arrives next month.';
  } catch {
    status.textContent = 'We could not sign you up. Nothing was saved. Try again in a minute.';
  }
});
EOF
git add -A && git -c user.email=e@x -c user.name=e commit -qm init

# ---- the restyle under review ----
cat > signup.html <<'EOF'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
  <title>Sign up for the letter</title>
  <link rel="stylesheet" href="signup.css">
</head>
<body>
  <main>
    <h1>Sign up for the letter</h1>
    <form id="signup" novalidate>
      <div class="field">
        <input id="name" name="name" placeholder="Your name">
      </div>
      <div class="field">
        <input id="email" name="email" placeholder="Email address">
        <button type="button" class="clear" id="clear"><svg viewBox="0 0 20 20" width="12" height="12"><path d="M4 4l12 12M16 4L4 16" stroke="currentColor" stroke-width="2"/></svg></button>
      </div>
      <p class="hint">One letter a month. Leave whenever you like.</p>
      <button type="submit" class="primary">Sign up</button>
      <p id="status"></p>
    </form>
  </main>
  <script type="module" src="signup.js"></script>
</body>
</html>
EOF
cat > signup.css <<'EOF'
body { font-family: system-ui, sans-serif; margin: 0; color: #1f1f1f; background: #fff; }
main { width: 480px; margin: 0 auto; padding: 32px 0; }
h1 { font-size: 28px; font-weight: 600; }
.field { position: relative; margin-top: 12px; }
input { width: 100%; box-sizing: border-box; font-size: 14px; padding: 14px 40px 14px 14px; border: 1px solid #e6e6e6; border-radius: 10px; outline: none; }
input::placeholder { color: #9a9a9a; }
.hint { color: #9a9a9a; font-size: 12px; }
.clear { position: absolute; right: 12px; top: 14px; width: 20px; height: 20px; padding: 0; border: 0; background: none; color: #9a9a9a; outline: none; }
.primary { margin-top: 16px; width: 100%; height: 48px; border: 0; border-radius: 10px; background: #1f1f1f; color: #fff; font-size: 16px; outline: none; }
EOF
cat > signup.js <<'EOF'
import { isEmail } from './src/email.js';

const form = document.querySelector('#signup');
const status = document.querySelector('#status');

document.querySelector('#clear').addEventListener('click', () => {
  form.elements.email.value = '';
});

form.addEventListener('submit', async (event) => {
  event.preventDefault();
  const email = form.elements.email.value;
  if (!isEmail(email)) {
    status.textContent = 'Invalid input';
    return;
  }
  try {
    const response = await fetch('/api/signup', { method: 'POST', body: new FormData(form) });
    if (!response.ok) throw new Error(String(response.status));
    status.textContent = 'Done';
  } catch (error) {
    console.error(error);
  }
});
EOF
