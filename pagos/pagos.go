package main

import (
	"encoding/json"
	"fmt"
	"html"
	"log"
	"net/http"
	"os"

	"github.com/gorilla/mux"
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

func main() {
	router := setupRouter()
	fmt.Println("Servidor de Pagos corriendo en el puerto 8003...")
	log.Fatal(http.ListenAndServe(":8003", router))
}

func setupRouter() *mux.Router {
	router := mux.NewRouter()
	router.HandleFunc("/", Index)
	router.HandleFunc("/records", GetPayments).Methods("GET")
	return router
}

func Index(w http.ResponseWriter, r *http.Request) {
	fmt.Fprintf(w, "Hello, %q", html.EscapeString(r.URL.Path))
}

func GetPayments(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json; charset=UTF-8")

	filePath := "/data/payment_records.json"

	if _, err := os.Stat(filePath); os.IsNotExist(err) {
		http.Error(w, "No se encontró el archivo payment_records.json", http.StatusNotFound)
		return
	}

	data, err := os.ReadFile(filePath)
	if err != nil {
		http.Error(w, "Error al leer el archivo de pagos", http.StatusInternalServerError)
		return
	}

	var paymentRecords PaymentRecords
	if err := json.Unmarshal(data, &paymentRecords); err != nil {
		http.Error(w, "Error al parsear el archivo JSON de pagos", http.StatusInternalServerError)
		return
	}

	w.WriteHeader(http.StatusOK)
	json.NewEncoder(w).Encode(paymentRecords)
}
