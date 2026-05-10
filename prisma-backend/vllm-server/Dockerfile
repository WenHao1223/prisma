FROM vllm/vllm-openai:latest

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Ensure `python` command exists (some base images only provide `python3`)
RUN ln -s /usr/bin/python3 /usr/local/bin/python || true

COPY . .

# Make start script executable
RUN chmod +x /app/scripts/start_vllm.sh

EXPOSE 8080

ENTRYPOINT ["/bin/bash", "/app/scripts/start_vllm.sh"]
