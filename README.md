# ApoioSearchImage

**ApoioSearchImage** is a Lazarus/FPC component designed to search, download, and manage images from the internet based on product codes and descriptions. It provides an easy-to-use interface for finding product images from various sources including Google Images and the Cosmos database.

## 📋 Table of Contents
- [Overview](#overview)
- [Features](#features)
- [Installation](#installation)
- [Usage](#usage)
- [Properties](#properties)
- [Methods](#methods)
- [Credits](#credits)
- [License](#license)

## 📘 Overview

ApoioSearchImage is a powerful component that allows developers to automatically search for and download product images from the internet. It can search on Google Images or query the Cosmos database for product images using product codes and descriptions. The component also provides a visual selector interface for users to choose from multiple search results.

## ⚡ Features

- **Multi-source image search**: Search on Google Images or query the Cosmos database
- **Automatic image downloading**: Download images based on product codes and descriptions
- **Visual image selector**: Interactive interface to choose from multiple search results
- **Format conversion**: Automatic conversion between different image formats
- **Base64 encoding**: Convert images to Base64 format for easy web integration
- **File management**: Automatic saving and organization of downloaded images
- **Image validation**: Verify and repair corrupted image files
- **Status display**: Optional progress indicator during image search

## 🛠️ Installation

1. Open Lazarus IDE
2. Go to **Component** → **Install/uninstall packages**
3. Click **Add** and navigate to the package file:
   - `ApoioSearchImagePkg.lpk`
4. Click **Save and rebuild IDE**
5. The component will be available in the **Apoio** component palette

## 📖 Usage

### Basic Usage Example

```pascal
procedure TForm1.Button1Click(Sender: TObject);
begin
  // Set the directory where images will be saved
  ApoioSearchImage1.CaminhoDaImagem := '/path/to/images/';
  
  // Search for an image using product code and description
  ApoioSearchImage1.Buscar('12345', 'Product Description', 'produto_img');
  
  // Display the found image
  if Assigned(ApoioSearchImage1.Imagem) then
    Image1.Picture.Assign(ApoioSearchImage1.Imagem.Graphic);
end;
```

### Advanced Usage

```pascal
// Enable Cosmos database search
ApoioSearchImage1.ConsultarNaCosmos := True;

// Enable image selector for user choice
ApoioSearchImage1.HabilitaSeletor := True;

// Show status bar during search
ApoioSearchImage1.MostrarBarraStatus := True;

// Perform the search
ApoioSearchImage1.Buscar('PROD001', 'Premium Product', 'my_product');

// Access image in Base64 format
var base64Image := ApoioSearchImage1.ImgBase64;
var imageSizeKB := ApoioSearchImage1.TamanhoKB;
```

## 🏷️ Properties

| Property | Type | Description |
|----------|------|-------------|
| `CaminhoDaImagem` | string | Directory path where images will be saved |
| `Imagem` | TPicture | The loaded image object |
| `ConsultarNaCosmos` | Boolean | Enable/disable search on Cosmos database |
| `HabilitaSeletor` | Boolean | Enable/disable visual image selector |
| `TipoImagem` | string | Type of image format |
| `ImgBase64` | string | Base64 representation of the image |
| `TamanhoKB` | Double | Size of the image in kilobytes |
| `MostrarBarraStatus` | Boolean | Show/hide status indicator during search |

## 🧰 Methods

### `Buscar(Codigo: string; Descricao: string; NomeDaImagem: string = '')`

Searches for and downloads an image based on product code and description.

**Parameters:**
- `Codigo`: Product code to search for
- `Descricao`: Product description to search for
- `NomeDaImagem`: Optional custom name for the saved image file

## 📁 File Structure

```
ApoioSearchImage/
├── ApoioSearchImage.pas      # Main component implementation
├── ApoioSearchImagePkg.lpk   # Lazarus package file
├── ApoioSearchImagePkg.pas   # Package registration
├── USeletor.pas              # Image selector form implementation
├── USeletor.lfm              # Image selector form layout
├── Frm_StatusX.pas           # Status form implementation
├── Frm_StatusX.lfm           # Status form layout
└── exemplo/                  # Example project
    └── ...
```

## 🤝 Credits

This project is a fork of **DTImagem** by Tiago Passarell DT.

Original repository: [https://github.com/tiagopassarelladt/DTImagem](https://github.com/tiagopassarelladt/DTImagem)

We acknowledge and thank Tiago Passarell DT for the original work that served as the foundation for this component.

## 📄 License

This project is available as part of the ApoioERP system. Please check the original project's license terms for usage rights.
