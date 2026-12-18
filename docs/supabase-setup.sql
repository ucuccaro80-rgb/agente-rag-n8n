-- Configuración del Vector Store en Supabase (pgvector) para el agente RAG de RRHH.
-- Ejecutar una sola vez en Supabase > SQL Editor > New query > Run.

-- 1. Habilitar la extensión de vectores
create extension if not exists vector;

-- 2. Tabla donde n8n guarda los fragmentos del manual
--    3072 dimensiones = tamaño de los vectores de gemini-embedding-001 (Google)
create table if not exists documents (
  id bigserial primary key,
  content text,          -- texto del fragmento
  metadata jsonb,        -- metadatos (fuente, versión, etc.)
  embedding vector(3072) -- vector del fragmento
);

-- 3. Función de búsqueda por similitud que usa el nodo Supabase Vector Store de n8n
create or replace function match_documents (
  query_embedding vector(3072),
  match_count int default null,
  filter jsonb default '{}'
) returns table (
  id bigint,
  content text,
  metadata jsonb,
  similarity float
)
language plpgsql
as $$
#variable_conflict use_column
begin
  return query
  select
    id,
    content,
    metadata,
    1 - (documents.embedding <=> query_embedding) as similarity
  from documents
  where metadata @> filter
  order by documents.embedding <=> query_embedding
  limit match_count;
end;
$$;

-- Para reindexar el manual cuando cambia (evita fragmentos duplicados):
-- truncate table documents;
