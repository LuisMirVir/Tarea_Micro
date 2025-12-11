package main

import (
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"

	"github.com/gorilla/mux"
)

const (
	filePath   = "/data/payment_records.json"
	serverPort = "8003"
)

type PaymentRecord struct {
	Amount          float64 `json:"amount"`
	TransactionType string  `json:"transaction_type"`
	Status          string  `json:"status"`
	CreationDate    string  `json:"creation_date"`
	TransactionID   string  `json:"transaction_id"`
	Source          string  `json:"source"`
}

type PaymentRecords map[string][]PaymentRecord

func readPaymentRecordsFromFile(path string) (PaymentRecords, error) {
	if _, err := os.Stat(path); os.IsNotExist(err) {
		return nil, fmt.Errorf("archivo no encontrado: %w", err)
	}

	data, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("error al leer archivo: %w", err)
	}

	var records PaymentRecords
	if err := json.Unmarshal(data, &records); err != nil {
		return nil, fmt.Errorf("error al parsear JSON: %w", err)
	}

	return records, nil
}

func GetPayments(w http.ResponseWriter, r *http.Request) {
	records, err := readPaymentRecordsFromFile(filePath)
	if err != nil {
		log.Printf("Error obteniendo pagos: %v", err)
		if os.IsNotExist(err) {
			http.Error(w, "No se encontró el archivo payment_records.json", http.StatusNotFound)
		} else {
			http.Error(w, "Error interno al leer o procesar el archivo de pagos", http.StatusInternalServerError)
		}
		return
	}

	w.Header().Set("Content-Type", "application/json; charset=UTF-8")
	if err := json.NewEncoder(w).Encode(records); err != nil {
		log.Printf("Error codificando respuesta JSON: %v", err)
		http.Error(w, "Error interno al procesar la respuesta.", http.StatusInternalServerError)
		return
	}
}

func setupRouter() *mux.Router {
	router := mux.NewRouter()
	router.HandleFunc("/records", GetPayments).Methods("GET")
	return router
}

func main() {
	router := setupRouter()
	log.Printf("Servidor de Pagos corriendo en el puerto %s...", serverPort)
	log.Fatal(http.ListenAndServe(":"+serverPort, router))
}
