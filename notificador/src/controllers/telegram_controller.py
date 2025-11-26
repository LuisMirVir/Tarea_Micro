from flask import request, jsonify
import json
import requests
from src.helpers.config import load_config
import tempfile
import os
from werkzeug.utils import secure_filename


class TelegramController:

    @staticmethod
    def send_message():
        message_text = request.form.get('message')

        if not message_text:
            return jsonify({"msg": "Mensaje de texto no proporcionado"}), 400

        config = load_config()
        token = config.get("TELEGRAM", "TOKEN", fallback=None)
        chat_id = config.get("TELEGRAM", "CHAT_ID", fallback=None)

        if not token or not chat_id:
            return jsonify({"msg": "Telegram token o chat_id no configurado"}), 500

        try:
            telegram_url = f"https://api.telegram.org/bot{token}/sendMessage"
            data = {
                'chat_id': chat_id,
                'text': message_text
            }
            response = requests.post(telegram_url, data=data)

            if response.status_code == 200:
                return jsonify({"msg": "Notificación enviada exitosamente"}), 200
            else:
                return jsonify({
                    "msg": "Error al enviar notificación a Telegram",
                    "telegram_response": response.text,
                    "status_code": response.status_code
                }), 500

        except Exception as e:
            return jsonify({"msg": f"Error interno procesando solicitud: {str(e)}"}), 500

    @staticmethod
    def send_message_with_document():
        message_text = request.form.get('message')
        document_file = request.files.get('document') 

        if not message_text:
            return jsonify({"msg": "Mensaje de texto no proporcionado"}), 400

        if not document_file or document_file.filename == '':
            return jsonify({"msg": "Archivo PDF no proporcionado"}), 400

        config = load_config()
        token = config.get("TELEGRAM", "TOKEN", fallback=None)
        chat_id = config.get("TELEGRAM", "CHAT_ID", fallback=None)

        if not token or not chat_id:
            return jsonify({"msg": "Telegram token o chat_id no configurado"}), 500

        try:
            filename = secure_filename(document_file.filename)
           
            with tempfile.NamedTemporaryFile(delete=False, suffix='.pdf') as temp_pdf:
                document_file.save(temp_pdf.name)
                temp_pdf_path = temp_pdf.name

            telegram_url = f"https://api.telegram.org/bot{token}/sendDocument"
            with open(temp_pdf_path, 'rb') as f:
                files = {'document': (filename, f, 'application/pdf')}
                data = {'chat_id': chat_id, 'caption': message_text}
                response = requests.post(telegram_url, files=files, data=data)

            os.unlink(temp_pdf_path)

            if response.status_code == 200:
                return jsonify({"msg": "Documento y notificación enviados exitosamente"}), 200
            else:
                return jsonify({
                    "msg": "Error al enviar documento a Telegram",
                    "telegram_response": response.text,
                    "status_code": response.status_code
                }), 500

        except Exception as e:
            if 'temp_pdf_path' in locals() and os.path.exists(temp_pdf_path):
                os.unlink(temp_pdf_path)
            return jsonify({"msg": f"Error interno procesando solicitud: {str(e)}"}), 500