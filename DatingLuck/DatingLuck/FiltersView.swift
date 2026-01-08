//
//  FiltersView.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 20/11/2025.
//

import SwiftUI

struct FiltersView: View {
    @ObservedObject var viewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss // Para cerrar la ventana
    
    var body: some View {
        NavigationView {
            Form {
                // --- SECCIÓN 1: DISTANCIA ---
                Section(header: Text("Distancia Máxima")) {
                    HStack {
                        Text("Hasta")
                        Spacer()
                        // Dividimos por 1000 para mostrar KM (el backend usa metros)
                        Text("\(Int(viewModel.filtroDistancia / 1000)) km")
                            .bold()
                            .foregroundColor(.pink)
                    }
                    
                    // Slider de 1km a 100km
                    Slider(value: $viewModel.filtroDistancia, in: 1000...100000, step: 1000)
                        .accentColor(.pink)
                }
                
                // --- SECCIÓN 2: GÉNERO ---
                Section(header: Text("Me interesan")) {
                    Picker("Género", selection: $viewModel.generoInteres) {
                        Text("Todos").tag("Todos")
                        Text("Hombres").tag("Hombre")
                        Text("Mujeres").tag("Mujer")
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                // --- SECCIÓN 3: RANGO DE EDAD ---
                Section(header: Text("Rango de Edad")) {
                    VStack(alignment: .leading) {
                        Text("Edad mínima: \(Int(viewModel.filtroEdadMin)) años")
                        Slider(value: $viewModel.filtroEdadMin, in: 18...99, step: 1)
                    }
                    .padding(.vertical, 5)
                    
                    VStack(alignment: .leading) {
                        Text("Edad máxima: \(Int(viewModel.filtroEdadMax)) años")
                        Slider(value: $viewModel.filtroEdadMax, in: 18...99, step: 1)
                    }
                    .padding(.vertical, 5)
                }
                
                // --- BOTÓN DE APLICAR ---
                Section {
                    Button(action: {
                        // 1. Validamos que min no sea mayor que max
                        if viewModel.filtroEdadMin > viewModel.filtroEdadMax {
                            viewModel.filtroEdadMin = viewModel.filtroEdadMax
                        }
                        
                        // 2. Recargamos el feed con los nuevos datos
                        Task {
                            await viewModel.cargarFeed()
                            dismiss() // Cerramos la ventana
                        }
                    }) {
                        Text("Aplicar Filtros")
                            .frame(maxWidth: .infinity)
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.pink)
                            .cornerRadius(10)
                    }
                    .listRowInsets(EdgeInsets()) // Para que el botón ocupe todo el ancho
                }
            }
            .navigationTitle("Filtros")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancelar") {
                        dismiss()
                    }
                }
            }
        }
    }
}
