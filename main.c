int _stdcall EsperarMemoria(void);
int _stdcall MostrarDetectada(void);
int _stdcall AbrirLecturas(int unidad);
int _stdcall MostrarLecturas(void);
int _stdcall GuardarResultados(int unidad);
int _stdcall MostrarFinal(void);
int _stdcall EsperarRetiro(int unidad);

int main(void)
{
    int unidad;

    while (1)
    {
        unidad = EsperarMemoria();
        MostrarDetectada();

        if (AbrirLecturas(unidad) && MostrarLecturas() && GuardarResultados(unidad))
        {
            MostrarFinal();
        }

        EsperarRetiro(unidad);
    }

    return 0;
}
