// Deploy as a Worker and configure BOT_TOKEN and WEBHOOK_SECRET as secrets.
// Register its HTTPS endpoint with Telegram setWebhook using the same secret_token.
export default {
  async fetch(request, env) {
    if (request.method !== 'POST') return new Response(null, { status: 405 });
    if (!env.WEBHOOK_SECRET || !env.BOT_TOKEN ||
        request.headers.get('X-Telegram-Bot-Api-Secret-Token') !== env.WEBHOOK_SECRET) {
      return new Response(null, { status: 403 });
    }
    const { message } = await request.json();
    if (message?.chat?.type === 'private' && /^\/start(?:@OneC_Academy_bot)?(?:\s|$)/i.test(message.text || '')) {
      const result = await fetch('https://api.telegram.org/bot' + env.BOT_TOKEN + '/sendMessage', {
        method: 'POST', headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ chat_id: message.chat.id, text: 'Открой курс и продолжи с текущего шага.',
          reply_markup: { is_persistent: true, resize_keyboard: true, keyboard: [[{ text: 'Учиться', style: 'primary', web_app: { url: 'https://molodoyromantik.github.io/terminal-1c/' } }]] } }),
      });
      if (!result.ok) return new Response(null, { status: result.status === 403 ? 200 : 502 });
    }
    return new Response('ok');
  },
};
