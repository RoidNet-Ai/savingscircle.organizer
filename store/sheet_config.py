"""The copy on each store frame, read by tools/store_frames.py and by the copy gates.

One file holds the words and the pixels: the compositor draws from CONFIG here, and
store-sheet/checks/price_gate.py reads the same CONFIG to check that no frame carries
a price or a free claim. The copy used to live in store/frames_copy.json, which the
gate could not read.

A change to a headline is a change here and a re-run. A change to the app is a
re-capture first: the compositor never runs the app.
"""

CONFIG = {
    "frames": {
        'en-US': [
            {
                "capture": 'home',
                "pill": 'JAMIYA ORGANIZER',
                "lines": [[('Every Circle, One View', False)]],
                "sub": 'Pots, turns and who owes what',
            },
            {
                "capture": 'detail',
                "pill": 'SAVINGS CIRCLE',
                "lines": [[('Rounds Tracked For You', False)]],
                "sub": 'Tick who paid, each round',
            },
            {
                "capture": 'members',
                "pill": 'SUSU & ROSCA',
                "lines": [[('Set The Payout Order', False)]],
                "sub": 'Draw it randomly or set it',
            },
            {
                "capture": 'schedule',
                "pill": 'PAYMENT SCHEDULE',
                "lines": [[('Never Miss A Due Date', False)]],
                "sub": 'All your circles in one list',
            },
            {
                "capture": 'reminders',
                "pill": 'REMINDERS',
                "lines": [[('Gentle Payment Reminders', False)]],
                "sub": 'A notice before each round',
            },
            {
                "capture": 'guide',
                "pill": 'HOW IT WORKS',
                "lines": [[('A Clear Guide Inside', False)]],
                "sub": 'Steps and tips for your circle',
            },
        ],
        'ar': [
            {
                "capture": 'home',
                "pill": 'منظّم الجمعية',
                "lines": [[('كل جمعياتك في شاشة', False)]],
                "sub": 'القبض والأدوار ومن لم يدفع',
            },
            {
                "capture": 'detail',
                "pill": 'جمعية الادخار',
                "lines": [[('تابع كل دورة', False)]],
                "sub": 'علّم من دفع في كل دورة',
            },
            {
                "capture": 'members',
                "pill": 'جمعية مالية',
                "lines": [[('رتّب أدوار القبض', False)]],
                "sub": 'بالقرعة أو يدويًا',
            },
            {
                "capture": 'schedule',
                "pill": 'جدول الدفعات',
                "lines": [[('لا تفوّت موعد دفعة', False)]],
                "sub": 'كل جمعياتك في قائمة',
            },
            {
                "capture": 'reminders',
                "pill": 'تذكيرات',
                "lines": [[('تذكيرات لطيفة بالدفع', False)]],
                "sub": 'تنبيه قبل كل دورة',
            },
            {
                "capture": 'guide',
                "pill": 'كيف تعمل',
                "lines": [[('دليل واضح داخل التطبيق', False)]],
                "sub": 'خطوات ونصائح لجمعيتك',
            },
        ],
        'es-419': [
            {
                "capture": 'home',
                "pill": 'TANDA Y PANDERO',
                "lines": [[('Todos Tus Círculos', False)]],
                "sub": 'Bolsa, turnos y quién debe',
            },
            {
                "capture": 'detail',
                "pill": 'CÍRCULO DE AHORRO',
                "lines": [[('Cada Ronda Al Día', False)]],
                "sub": 'Marca quién ya pagó',
            },
            {
                "capture": 'members',
                "pill": 'TANDA',
                "lines": [[('Define El Orden', False)]],
                "sub": 'Sorteo o a tu manera',
            },
            {
                "capture": 'schedule',
                "pill": 'CALENDARIO',
                "lines": [[('Ningún Pago Olvidado', False)]],
                "sub": 'Todos los círculos en lista',
            },
            {
                "capture": 'reminders',
                "pill": 'RECORDATORIOS',
                "lines": [[('Recordatorios Suaves', False)]],
                "sub": 'Aviso antes de cada ronda',
            },
            {
                "capture": 'guide',
                "pill": 'CÓMO FUNCIONA',
                "lines": [[('Guía Clara Incluida', False)]],
                "sub": 'Pasos y consejos',
            },
        ],
        'fr-FR': [
            {
                "capture": 'home',
                "pill": 'TONTINE',
                "lines": [[('Tous Tes Cercles', False)]],
                "sub": 'Cagnotte, tours et retards',
            },
            {
                "capture": 'detail',
                "pill": "CERCLE D'ÉPARGNE",
                "lines": [[('Chaque Tour Suivi', False)]],
                "sub": 'Coche qui a déjà payé',
            },
            {
                "capture": 'members',
                "pill": 'TONTINE',
                "lines": [[("Fixe L'Ordre", False)]],
                "sub": 'Tirage au sort ou à la main',
            },
            {
                "capture": 'schedule',
                "pill": 'CALENDRIER',
                "lines": [[('Aucune Échéance Ratée', False)]],
                "sub": 'Tous tes cercles en une liste',
            },
            {
                "capture": 'reminders',
                "pill": 'RAPPELS',
                "lines": [[('Rappels Discrets', False)]],
                "sub": 'Un avis avant chaque tour',
            },
            {
                "capture": 'guide',
                "pill": 'COMMENT ÇA MARCHE',
                "lines": [[('Un Guide Clair', False)]],
                "sub": 'Étapes et conseils',
            },
        ],
    },
}


def as_frames():
    """The frame copy per locale, for a caller that wants only the words."""
    return CONFIG["frames"]
