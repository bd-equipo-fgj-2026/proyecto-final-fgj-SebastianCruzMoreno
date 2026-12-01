from datetime import date, time
from decimal import Decimal
from typing import Literal
from pydantic import BaseModel, ConfigDict, Field


class CategoriaBase(BaseModel):
    nombre_categoria: str = Field(..., max_length=120)

class CategoriaOut(CategoriaBase):
    categoria_id: int
    model_config = ConfigDict(from_attributes=True)


class DelitoBase(BaseModel):
    nombre_delito: str = Field(..., max_length=250)
    categoria_id: int

class DelitoOut(DelitoBase):
    delito_id: int
    model_config = ConfigDict(from_attributes=True)


class TerritorioBase(BaseModel):
    nombre_territorio: str = Field(..., max_length=120)
    es_cdmx: bool = False

class TerritorioOut(TerritorioBase):
    territorio_id: int
    model_config = ConfigDict(from_attributes=True)


class ColoniaBase(BaseModel):
    nombre_colonia: str = Field(..., max_length=180)
    territorio_id: int

class ColoniaOut(ColoniaBase):
    colonia_id: int
    model_config = ConfigDict(from_attributes=True)


class CatalogoSimpleBase(BaseModel):
    nombre: str = Field(..., max_length=100)


class RegistroVictimaBase(BaseModel):
    fecha_inicio: date
    hora_inicio: time | None = None
    fecha_hecho: date | None = None
    hora_hecho: time | None = None
    sexo: Literal["FEMENINO", "MASCULINO", "NO ESPECIFICADO"]
    edad: int | None = Field(default=None, ge=0, le=120)
    latitud: Decimal | None = Field(default=None, ge=Decimal("14.5"), le=Decimal("32.8"))
    longitud: Decimal | None = Field(default=None, ge=Decimal("-118.4"), le=Decimal("-86.7"))
    delito_id: int
    competencia_id: int
    colonia_id: int
    tipo_persona_id: int
    calidad_id: int

class RegistroVictimaOut(RegistroVictimaBase):
    registro_id: int
    model_config = ConfigDict(from_attributes=True)