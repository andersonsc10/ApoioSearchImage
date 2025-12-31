unit Unit1;

{$mode objfpc}{$H+}

interface

uses

  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,

  ApoioSearchImage;



type



  { TForm1 }



  TForm1 = class(TForm)

    Button1: TButton;

    ApoioSearchImage1: TApoioSearchImage;

    Edit1: TEdit;

    Image1: TImage;

    procedure Button1Click(Sender: TObject);

  private



  public



  end;



var

  Form1: TForm1;



implementation



{$R *.lfm}



{ TForm1 }



procedure TForm1.Button1Click(Sender: TObject);

begin

     ApoioSearchImage1.CaminhoDaImagem:='/home/user/tmp/';

     ApoioSearchImage1.Buscar('', Edit1.Text, 'produto_img');

     if Assigned(ApoioSearchImage1.Imagem) then

        Image1.Picture.Assign(ApoioSearchImage1.Imagem.Graphic);



end;

end.

