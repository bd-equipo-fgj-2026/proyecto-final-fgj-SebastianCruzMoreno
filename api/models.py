from datetime import date, time
from decimal import Decimal
from sqlalchemy import (
    BigInteger, Boolean, Date, ForeignKey, Integer, Numeric, SmallInteger, String, Time
)
from sqlalchemy.orm import Mapped, mapped_column
from database import Base


class CategoriaDelito(Base):
    __tablename__ = "categorias_delito"
    __table_args__ = {"schema": "prod"}

    categoria_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre_categoria: Mapped[str] = mapped_column(String(120), unique=True, nullable=False)


class Delito(Base):
    __tablename__ = "delitos"
    __table_args__ = {"schema": "prod"}

    delito_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre_delito: Mapped[str] = mapped_column(String(250), nullable=False)
    categoria_id: Mapped[int] = mapped_column(ForeignKey("prod.categorias_delito.categoria_id"), nullable=False)


class Competencia(Base):
    __tablename__ = "competencias"
    __table_args__ = {"schema": "prod"}

    competencia_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre_competencia: Mapped[str] = mapped_column(String(100), unique=True, nullable=False)


class Territorio(Base):
    __tablename__ = "territorios"
    __table_args__ = {"schema": "prod"}

    territorio_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre_territorio: Mapped[str] = mapped_column(String(120), unique=True, nullable=False)
    es_cdmx: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)


class Colonia(Base):
    __tablename__ = "colonias"
    __table_args__ = {"schema": "prod"}

    colonia_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre_colonia: Mapped[str] = mapped_column(String(180), nullable=False)
    territorio_id: Mapped[int] = mapped_column(ForeignKey("prod.territorios.territorio_id"), nullable=False)


class TipoPersona(Base):
    __tablename__ = "tipos_persona"
    __table_args__ = {"schema": "prod"}

    tipo_persona_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre_tipo: Mapped[str] = mapped_column(String(50), unique=True, nullable=False)


class CalidadJuridica(Base):
    __tablename__ = "calidades_juridicas"
    __table_args__ = {"schema": "prod"}

    calidad_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    nombre_calidad: Mapped[str] = mapped_column(String(100), unique=True, nullable=False)


class RegistroVictima(Base):
    __tablename__ = "registros_victimas"
    __table_args__ = {"schema": "prod"}

    registro_id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    fecha_inicio: Mapped[date] = mapped_column(Date, nullable=False)
    hora_inicio: Mapped[time | None] = mapped_column(Time)
    fecha_hecho: Mapped[date | None] = mapped_column(Date)
    hora_hecho: Mapped[time | None] = mapped_column(Time)
    sexo: Mapped[str] = mapped_column(String(20), nullable=False)
    edad: Mapped[int | None] = mapped_column(SmallInteger)
    latitud: Mapped[Decimal | None] = mapped_column(Numeric(10, 7))
    longitud: Mapped[Decimal | None] = mapped_column(Numeric(10, 7))
    delito_id: Mapped[int] = mapped_column(ForeignKey("prod.delitos.delito_id"), nullable=False)
    competencia_id: Mapped[int] = mapped_column(ForeignKey("prod.competencias.competencia_id"), nullable=False)
    colonia_id: Mapped[int] = mapped_column(ForeignKey("prod.colonias.colonia_id"), nullable=False)
    tipo_persona_id: Mapped[int] = mapped_column(ForeignKey("prod.tipos_persona.tipo_persona_id"), nullable=False)
    calidad_id: Mapped[int] = mapped_column(ForeignKey("prod.calidades_juridicas.calidad_id"), nullable=False)