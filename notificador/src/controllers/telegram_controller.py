from flask import request, jsonify
import requests
import tempfile
import os
from werkzeug.utils import secure_filename
from src.helpers.config import load_config


class TelegramController:

    @staticmethod
    def _get_telegram_credentials():
        config = load_config()
        token = config.get("TELEGRAM", "TOKEN", fallback=None)
        chat_id = config.get("TELEGRAM", "CHAT_ID", fallback=None)

        if not token or not chat_id:
            return None, None, jsonify({"msg": "Telegram token o chat_id no configurado"}), 500
        
        return token, chat_id, None, None

    @staticmethod
    def _send_telegram_request(endpoint, data=None, files=None):
        try:
            response = requests.post(endpoint, data=data, files=files)
            if response.status_code == 200:
                return True, response
            else:
                return False, response
        except Exception as e:
            return False, str(e)

    @staticmethod
    def send_message():
        message_text = request.form.get('message')

        if not message_text:
            return jsonify({"msg": "Mensaje de texto no proporcionado"}), 400

        token, chat_id, error, status = TelegramController._get_telegram_credentials()
        if error:
            return error, status

        telegram_url = f"https://api.telegram.org/bot{token}/sendMessage"
        data = {'chat_id': chat_id, 'text': message_text}

        ok, resp = TelegramController._send_telegram_request(telegram_url, data=data)

        if ok:
            return jsonify({"msg": "Notificación enviada exitosamente"}), 200
        else:
            return jsonify({
                "msg": "Error al enviar notificación a Telegram",
                "telegram_response": resp if isinstance(resp, str) else resp.text
            }), 500


    @staticmethod
    def send_message_with_document():
        message_text = request.form.get('message')
        document_file = request.files.get('document')

        if not message_text:
            return jsonify({"msg": "Mensaje de texto no proporcionado"}), 400
        
        if not document_file or document_file.filename == '':
            return jsonify({"msg": "Archivo PDF no proporcionado"}), 400

        token, chat_id, error, status = TelegramController._get_telegram_credentials()
        if error:
            return error, status

        filename = secure_filename(document_file.filename)

        try:
            with tempfile.NamedTemporaryFile(delete=False, suffix='.pdf') as temp_pdf:
                document_file.save(temp_pdf.name)
                temp_pdf_path = temp_pdf.name

            telegram_url = f"https://api.telegram.org/bot{token}/sendDocument"

          
            with open(temp_pdf_path, 'rb') as f:
                files = {'document': (filename, f, 'application/pdf')}
                data = {'chat_id': chat_id, 'caption': message_text}
                ok, resp = TelegramController._send_telegram_request(telegram_url, data=data, files=files)

        finally:
            if 'temp_pdf_path' in locals() and os.path.exists(temp_pdf_path):
                os.unlink(temp_pdf_path)

        if ok:
            return jsonify({"msg": "Documento y notificación enviados exitosamente"}), 200
        else:
            return jsonify({
                "msg": "Error al enviar documento a Telegram",
                "telegram_response": resp if isinstance(resp, str) else resp.text
            }), 500
