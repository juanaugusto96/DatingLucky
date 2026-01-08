//
//  PerfilView.swift
//  DatingLuck
//
//  Created by Juan.A.Roldan on 19/11/2025.
//

import SwiftUI
import PhotosUI

// Estructura auxiliar para manejar el estado de cada casillero
struct FotoSlot: Identifiable {
    let id: Int
    var url: String?       // Si viene del servidor
    var nuevaImagen: UIImage? // Si la acabas de seleccionar
    
    var estaVacio: Bool {
        return url == nil && nuevaImagen == nil
    }
}

struct PerfilView: View {
    @ObservedObject var viewModel: AuthViewModel
    
    // Datos de Texto
    @State private var bio: String = ""
    @State private var generoSeleccionado = "Hombre"
    @State private var mostrandoAlertaCerrar = false
    
    // --- LÓGICA DE LOS 6 SLOTS ---
    // Inicializamos 6 espacios vacíos (IDs 0 al 5)
    @State private var slots: [FotoSlot] = (0..<6).map { FotoSlot(id: $0) }
    
    let generosDisponibles = ["Hombre", "Mujer", "Otro"]
    
    // Grid de 3 columnas (para que queden 3 arriba y 3 abajo)
    let columnas = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    
                    // 1. CABECERA (FOTO PRINCIPAL)
                    // Mostramos el primer slot (índice 0) como foto de perfil grande
                    ZStack {
                        Circle()
                            .fill(Color.pink)
                            .frame(width: 124, height: 124)
                        
                        if let img = slots[0].nuevaImagen {
                            // Muestra la nueva seleccionada
                            Image(uiImage: img)
                                .resizable().scaledToFill()
                                .frame(width: 120, height: 120).clipShape(Circle())
                        } else if let url = slots[0].url {
                            // Muestra la del servidor
                            AsyncImage(url: URL(string: url)) { i in i.resizable().scaledToFill() } placeholder: { ProgressView().tint(.white) }
                                .frame(width: 120, height: 120).clipShape(Circle())
                        } else {
                            // Vacío
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 120)).foregroundColor(.white)
                        }
                    }
                    .padding(.top)
                    
                    Text("Editar Perfil").font(.title2).bold()
                    Divider()
                    
                    // 2. GRID DE 6 TARJETAS (3x2)
                    VStack(alignment: .leading) {
                        Text("Mis Fotos (Máx 6)")
                            .font(.headline)
                            .padding(.leading)
                        
                        LazyVGrid(columns: columnas, spacing: 15) {
                            ForEach(0..<6) { index in
                                SlotFotoView(
                                    slot: $slots[index], // Pasamos el slot binding
                                    onDelete: {
                                        borrarFoto(en: index)
                                    },
                                    onImageSelected: { imagen in
                                        // Cuando el usuario elige una foto, actualizamos este slot
                                        slots[index].nuevaImagen = imagen
                                    }
                                )
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    Divider()
                    
                    // 3. DATOS
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Sobre mí").font(.headline)
                        TextEditor(text: $bio)
                            .frame(height: 100).padding(4)
                            .background(Color.gray.opacity(0.1)).cornerRadius(8)
                        
                        Text("Género").font(.headline)
                        Picker("Género", selection: $generoSeleccionado) {
                            ForEach(generosDisponibles, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                    }
                    .padding()
                    
                    // 4. BOTÓN GUARDAR
                    Button(action: guardarCambios) {
                        if viewModel.isLoading {
                            ProgressView().tint(.white)
                        } else {
                            Text("Guardar Cambios").font(.headline)
                        }
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.pink)
                    .cornerRadius(15)
                    .padding(.horizontal)
                    .disabled(viewModel.isLoading)
                    
                    // 5. CERRAR SESIÓN
                    Button("Cerrar Sesión") { mostrandoAlertaCerrar = true }
                        .foregroundColor(.red).padding()
                        .alert(isPresented: $mostrandoAlertaCerrar) {
                            Alert(title: Text("¿Salir?"), primaryButton: .destructive(Text("Salir")) { viewModel.cerrarSesion() }, secondaryButton: .cancel())
                        }
                    
                    Spacer(minLength: 50)
                }
            }
            .navigationTitle("Mi Perfil")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                cargarDatosIniciales()
            }
            // Escucha cambios remotos para mantener sincronía
            .onChange(of: viewModel.miPerfil?.id) { _ in
                cargarDatosIniciales()
            }
        }
    }
    
    // --- LÓGICA ---
    
    func cargarDatosIniciales() {
        Task {
            if viewModel.miPerfil == nil {
                await viewModel.cargarMiPerfil()
            }
            
            if let perfil = viewModel.miPerfil {
                self.bio = perfil.bio ?? ""
                self.generoSeleccionado = perfil.genero ?? "Hombre"
                
                // Mapeamos las fotos del servidor a los slots
                let serverFotos = perfil.fotos ?? []
                
                // Reiniciamos los slots manteniendo el orden
                for i in 0..<6 {
                    if i < serverFotos.count {
                        // Si hay foto en el server para este índice, la ponemos
                        slots[i].url = serverFotos[i]
                        slots[i].nuevaImagen = nil // Limpiamos cualquier local vieja
                    } else {
                        // Si no, está vacío
                        slots[i].url = nil
                        slots[i].nuevaImagen = nil
                    }
                }
            }
        }
    }
    
    func borrarFoto(en index: Int) {
        // Si era una foto del servidor, hay que borrarla en el backend
        if let url = slots[index].url {
            Task {
                await viewModel.borrarFoto(urlFoto: url)
                // Al volver de borrar, recargamos todo
                await viewModel.cargarMiPerfil()
                cargarDatosIniciales()
            }
        }
        
        // Si era una foto local nueva, simplemente la quitamos del slot
        slots[index].nuevaImagen = nil
        slots[index].url = nil
    }
    
    func guardarCambios() {
        Task {
            // 1. Guardar texto
            await viewModel.actualizarPerfil(bio: bio, genero: generoSeleccionado)
            
            // 2. Recolectar TODAS las imágenes nuevas de los slots
            let nuevasImagenes = slots.compactMap { $0.nuevaImagen }
            
            if !nuevasImagenes.isEmpty {
                await viewModel.subirFotos(imagenes: nuevasImagenes)
            }
            
            // 3. Recargar perfil para que el servidor nos de las URLs definitivas
            await viewModel.cargarMiPerfil()
            
            // 4. Actualizar la UI con la verdad del servidor
            cargarDatosIniciales()
        }
    }
}

// --- SUBVISTA DE LA TARJETA INDIVIDUAL (SLOT) ---
struct SlotFotoView: View {
    @Binding var slot: FotoSlot
    var onDelete: () -> Void
    var onImageSelected: (UIImage) -> Void
    
    @State private var selectedItem: PhotosPickerItem? = nil
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            
            // CONTENIDO PRINCIPAL
            Group {
                if let nueva = slot.nuevaImagen {
                    // Caso A: Imagen Nueva Local
                    Image(uiImage: nueva)
                        .resizable().scaledToFill()
                } else if let url = slot.url {
                    // Caso B: Imagen del Servidor
                    AsyncImage(url: URL(string: url)) { i in i.resizable().scaledToFill() } placeholder: { Color.gray.opacity(0.3) }
                } else {
                    // Caso C: Vacío (Placeholder)
                    ZStack {
                        Color.gray.opacity(0.1)
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(style: StrokeStyle(lineWidth: 2, dash: [5]))
                            .foregroundColor(.pink.opacity(0.5))
                        Image(systemName: "plus")
                            .font(.title)
                            .foregroundColor(.pink)
                    }
                }
            }
            .frame(width: 100, height: 140)
            .cornerRadius(10)
            .clipped()
            
            // CAPA DE INTERACCIÓN (Picker o Botón Borrar)
            if slot.estaVacio {
                // Si está vacío, toda la tarjeta es un botón para subir foto
                PhotosPicker(selection: $selectedItem, matching: .images) {
                    Color.clear // Invisible, pero clickable sobre el ZStack
                }
                .frame(width: 100, height: 140)
            } else {
                // Si tiene foto, mostramos botón borrar
                Button(action: onDelete) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.red)
                        .background(Circle().fill(Color.white))
                        .font(.title2)
                }
                .offset(x: 8, y: -8)
            }
        }
        // Lógica cuando se selecciona una foto
        .onChange(of: selectedItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    onImageSelected(image) // Avisamos al padre
                    selectedItem = nil // Reseteamos para poder elegir otra si queremos
                }
            }
        }
    }
}
