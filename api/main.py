from fastapi import Depends, FastAPI, HTTPException, Query, status
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session
from database import get_db
import models
import schemas

app = FastAPI(
    title="API FGJ CDMX - Víctimas en Carpetas de Investigación (4FN)",
    version="1.0.0",
    description="API REST CRUD sobre el esquema normalizado en 4FN de PostgreSQL.",
)


def commit_or_409(db: Session):
    try:
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Violación de integridad referencial o restricción única: {exc.orig}",
        )


# -------------------- CATEGORÍAS DE DELITO --------------------
@app.get("/categorias-delito", response_model=list[schemas.CategoriaOut], tags=["Categorías"])
def list_categorias(skip: int = 0, limit: int = Query(50, le=200), db: Session = Depends(get_db)):
    return db.query(models.CategoriaDelito).offset(skip).limit(limit).all()

@app.get("/categorias-delito/{categoria_id}", response_model=schemas.CategoriaOut, tags=["Categorías"])
def get_categoria(categoria_id: int, db: Session = Depends(get_db)):
    obj = db.get(models.CategoriaDelito, categoria_id)
    if not obj:
        raise HTTPException(404, "Categoría no encontrada")
    return obj

@app.post("/categorias-delito", response_model=schemas.CategoriaOut, status_code=201, tags=["Categorías"])
def create_categoria(payload: schemas.CategoriaBase, db: Session = Depends(get_db)):
    obj = models.CategoriaDelito(nombre_categoria=payload.nombre_categoria.upper().strip())
    db.add(obj)
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.put("/categorias-delito/{categoria_id}", response_model=schemas.CategoriaOut, tags=["Categorías"])
def update_categoria(categoria_id: int, payload: schemas.CategoriaBase, db: Session = Depends(get_db)):
    obj = db.get(models.CategoriaDelito, categoria_id)
    if not obj:
        raise HTTPException(404, "Categoría no encontrada")
    obj.nombre_categoria = payload.nombre_categoria.upper().strip()
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.delete("/categorias-delito/{categoria_id}", status_code=204, tags=["Categorías"])
def delete_categoria(categoria_id: int, db: Session = Depends(get_db)):
    obj = db.get(models.CategoriaDelito, categoria_id)
    if not obj:
        raise HTTPException(404, "Categoría no encontrada")
    db.delete(obj)
    commit_or_409(db)


# -------------------- DELITOS --------------------
@app.get("/delitos", response_model=list[schemas.DelitoOut], tags=["Delitos"])
def list_delitos(categoria_id: int | None = None, skip: int = 0, limit: int = Query(50, le=200), db: Session = Depends(get_db)):
    q = db.query(models.Delito)
    if categoria_id is not None:
        q = q.filter(models.Delito.categoria_id == categoria_id)
    return q.offset(skip).limit(limit).all()

@app.get("/delitos/{delito_id}", response_model=schemas.DelitoOut, tags=["Delitos"])
def get_delito(delito_id: int, db: Session = Depends(get_db)):
    obj = db.get(models.Delito, delito_id)
    if not obj:
        raise HTTPException(404, "Delito no encontrado")
    return obj

@app.post("/delitos", response_model=schemas.DelitoOut, status_code=201, tags=["Delitos"])
def create_delito(payload: schemas.DelitoBase, db: Session = Depends(get_db)):
    obj = models.Delito(nombre_delito=payload.nombre_delito.upper().strip(), categoria_id=payload.categoria_id)
    db.add(obj)
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.put("/delitos/{delito_id}", response_model=schemas.DelitoOut, tags=["Delitos"])
def update_delito(delito_id: int, payload: schemas.DelitoBase, db: Session = Depends(get_db)):
    obj = db.get(models.Delito, delito_id)
    if not obj:
        raise HTTPException(404, "Delito no encontrado")
    obj.nombre_delito = payload.nombre_delito.upper().strip()
    obj.categoria_id = payload.categoria_id
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.delete("/delitos/{delito_id}", status_code=204, tags=["Delitos"])
def delete_delito(delito_id: int, db: Session = Depends(get_db)):
    obj = db.get(models.Delito, delito_id)
    if not obj:
        raise HTTPException(404, "Delito no encontrado")
    db.delete(obj)
    commit_or_409(db)


# -------------------- TERRITORIOS Y COLONIAS --------------------
@app.get("/territorios", response_model=list[schemas.TerritorioOut], tags=["Geografía"])
def list_territorios(es_cdmx: bool | None = None, skip: int = 0, limit: int = Query(50, le=200), db: Session = Depends(get_db)):
    q = db.query(models.Territorio)
    if es_cdmx is not None:
        q = q.filter(models.Territorio.es_cdmx == es_cdmx)
    return q.offset(skip).limit(limit).all()

@app.post("/territorios", response_model=schemas.TerritorioOut, status_code=201, tags=["Geografía"])
def create_territorio(payload: schemas.TerritorioBase, db: Session = Depends(get_db)):
    obj = models.Territorio(nombre_territorio=payload.nombre_territorio.upper().strip(), es_cdmx=payload.es_cdmx)
    db.add(obj)
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.put("/territorios/{territorio_id}", response_model=schemas.TerritorioOut, tags=["Geografía"])
def update_territorio(territorio_id: int, payload: schemas.TerritorioBase, db: Session = Depends(get_db)):
    obj = db.get(models.Territorio, territorio_id)
    if not obj:
        raise HTTPException(404, "Territorio no encontrado")
    obj.nombre_territorio = payload.nombre_territorio.upper().strip()
    obj.es_cdmx = payload.es_cdmx
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.delete("/territorios/{territorio_id}", status_code=204, tags=["Geografía"])
def delete_territorio(territorio_id: int, db: Session = Depends(get_db)):
    obj = db.get(models.Territorio, territorio_id)
    if not obj:
        raise HTTPException(404, "Territorio no encontrado")
    db.delete(obj)
    commit_or_409(db)

@app.get("/colonias", response_model=list[schemas.ColoniaOut], tags=["Geografía"])
def list_colonias(territorio_id: int | None = None, skip: int = 0, limit: int = Query(50, le=200), db: Session = Depends(get_db)):
    q = db.query(models.Colonia)
    if territorio_id is not None:
        q = q.filter(models.Colonia.territorio_id == territorio_id)
    return q.offset(skip).limit(limit).all()

@app.post("/colonias", response_model=schemas.ColoniaOut, status_code=201, tags=["Geografía"])
def create_colonia(payload: schemas.ColoniaBase, db: Session = Depends(get_db)):
    obj = models.Colonia(nombre_colonia=payload.nombre_colonia.upper().strip(), territorio_id=payload.territorio_id)
    db.add(obj)
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.put("/colonias/{colonia_id}", response_model=schemas.ColoniaOut, tags=["Geografía"])
def update_colonia(colonia_id: int, payload: schemas.ColoniaBase, db: Session = Depends(get_db)):
    obj = db.get(models.Colonia, colonia_id)
    if not obj:
        raise HTTPException(404, "Colonia no encontrada")
    obj.nombre_colonia = payload.nombre_colonia.upper().strip()
    obj.territorio_id = payload.territorio_id
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.delete("/colonias/{colonia_id}", status_code=204, tags=["Geografía"])
def delete_colonia(colonia_id: int, db: Session = Depends(get_db)):
    obj = db.get(models.Colonia, colonia_id)
    if not obj:
        raise HTTPException(404, "Colonia no encontrada")
    db.delete(obj)
    commit_or_409(db)


# -------------------- CATÁLOGOS AUXILIARES (COMPETENCIAS, TIPOS, CALIDADES) --------------------
@app.get("/competencias", tags=["Catálogos"])
def list_competencias(db: Session = Depends(get_db)):
    return db.query(models.Competencia).all()

@app.post("/competencias", status_code=201, tags=["Catálogos"])
def create_competencia(payload: schemas.CatalogoSimpleBase, db: Session = Depends(get_db)):
    obj = models.Competencia(nombre_competencia=payload.nombre.upper().strip())
    db.add(obj)
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.get("/tipos-persona", tags=["Catálogos"])
def list_tipos_persona(db: Session = Depends(get_db)):
    return db.query(models.TipoPersona).all()

@app.get("/calidades-juridicas", tags=["Catálogos"])
def list_calidades_juridicas(db: Session = Depends(get_db)):
    return db.query(models.CalidadJuridica).all()


# -------------------- REGISTROS DE VÍCTIMAS (CRUD COMPLETO) --------------------
@app.get("/victimas", response_model=list[schemas.RegistroVictimaOut], tags=["Víctimas"])
def list_victimas(
    delito_id: int | None = None,
    colonia_id: int | None = None,
    sexo: str | None = None,
    skip: int = 0,
    limit: int = Query(50, le=200),
    db: Session = Depends(get_db),
):
    q = db.query(models.RegistroVictima)
    if delito_id is not None:
        q = q.filter(models.RegistroVictima.delito_id == delito_id)
    if colonia_id is not None:
        q = q.filter(models.RegistroVictima.colonia_id == colonia_id)
    if sexo is not None:
        q = q.filter(models.RegistroVictima.sexo == sexo.upper())
    return q.order_by(models.RegistroVictima.registro_id).offset(skip).limit(limit).all()

@app.get("/victimas/{registro_id}", response_model=schemas.RegistroVictimaOut, tags=["Víctimas"])
def get_victima(registro_id: int, db: Session = Depends(get_db)):
    obj = db.get(models.RegistroVictima, registro_id)
    if not obj:
        raise HTTPException(404, "Registro de víctima no encontrado")
    return obj

@app.post("/victimas", response_model=schemas.RegistroVictimaOut, status_code=201, tags=["Víctimas"])
def create_victima(payload: schemas.RegistroVictimaBase, db: Session = Depends(get_db)):
    obj = models.RegistroVictima(**payload.model_dump())
    db.add(obj)
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.put("/victimas/{registro_id}", response_model=schemas.RegistroVictimaOut, tags=["Víctimas"])
def update_victima(registro_id: int, payload: schemas.RegistroVictimaBase, db: Session = Depends(get_db)):
    obj = db.get(models.RegistroVictima, registro_id)
    if not obj:
        raise HTTPException(404, "Registro de víctima no encontrado")
    for field, value in payload.model_dump().items():
        setattr(obj, field, value)
    commit_or_409(db)
    db.refresh(obj)
    return obj

@app.delete("/victimas/{registro_id}", status_code=204, tags=["Víctimas"])
def delete_victima(registro_id: int, db: Session = Depends(get_db)):
    obj = db.get(models.RegistroVictima, registro_id)
    if not obj:
        raise HTTPException(404, "Registro de víctima no encontrado")
    db.delete(obj)
    commit_or_409(db)